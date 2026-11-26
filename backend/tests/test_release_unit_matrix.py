import json
from datetime import datetime, timedelta, timezone

import jwt
import pytest

from app.services.auth_service import (
    decode_token,
    issue_token,
    validate_email,
    validate_password,
)
from app.services.manifest_parser import parse_package_json, parse_requirements_txt
from app.services.monitoring_rules import calculate_drift, risk_status
from app.services.repository_url import InvalidRepositoryUrl, parse_repository_url
from app.services.scan_rules import build_vulnerabilities
from app.services.severity import normalize_severity

pytestmark = pytest.mark.unit

SECRET = "release-unit-test-secret-with-at-least-thirty-two-characters"

VALID_REPOSITORIES = [
    ("https://github.com/a/b", "https://github.com/a/b", "a", "b"),
    ("https://gitlab.com/a/b", "https://gitlab.com/a/b", "a", "b"),
    ("https://github.com/a/b/", "https://github.com/a/b", "a", "b"),
    ("https://github.com/a/b.git", "https://github.com/a/b", "a", "b"),
    ("https://github.com/a/b.git/", "https://github.com/a/b", "a", "b"),
    (" HTTPS://GITHUB.COM/a/b ", "https://github.com/a/b", "a", "b"),
    ("https://gitlab.com/Group/Project", "https://gitlab.com/Group/Project", "Group", "Project"),
    ("https://github.com/owner_1/repo_2", "https://github.com/owner_1/repo_2", "owner_1", "repo_2"),
    (
        "https://github.com/org-name/repo-name",
        "https://github.com/org-name/repo-name",
        "org-name",
        "repo-name",
    ),
    (
        "https://github.com/org.name/repo.name",
        "https://github.com/org.name/repo.name",
        "org.name",
        "repo.name",
    ),
    ("https://github.com/123/456", "https://github.com/123/456", "123", "456"),
    ("https://gitlab.com/A1/B2.git", "https://gitlab.com/A1/B2", "A1", "B2"),
    ("https://github.com/a/.hidden", "https://github.com/a/.hidden", "a", ".hidden"),
    ("https://github.com/a/repo--x", "https://github.com/a/repo--x", "a", "repo--x"),
    ("https://gitlab.com/_owner/repo_", "https://gitlab.com/_owner/repo_", "_owner", "repo_"),
]

INVALID_REPOSITORIES = [
    "",
    "   ",
    "http://github.com/a/b",
    "git://github.com/a/b",
    "https://evilgithub.com/a/b",
    "https://github.com.evil.example/a/b",
    "https://user:password@github.com/a/b",
    "https://github.com:443/a/b",
    "https://github.com:bad/a/b",
    "https://github.com/a/b?token=secret",
    "https://github.com/a/b#fragment",
    "https://github.com/a",
    "https://github.com/a/b/tree/main",
    "https://github.com/a/b%20c",
    "https://github.com/../b",
]


@pytest.mark.parametrize(("raw", "canonical", "owner", "repo"), VALID_REPOSITORIES)
def test_repository_canonical_contract(raw, canonical, owner, repo):
    parsed = parse_repository_url(raw)
    assert (parsed.repository_url, parsed.owner, parsed.repository_name) == (
        canonical,
        owner,
        repo,
    )


@pytest.mark.parametrize("raw", INVALID_REPOSITORIES)
def test_repository_rejects_untrusted_url(raw):
    with pytest.raises(InvalidRepositoryUrl):
        parse_repository_url(raw)


REQUIREMENT_CASES = [
    ("requests==2.32.0", [("requests", "2.32.0")], 0),
    ("Foo_Bar==1.0", [("foo-bar", "1.0")], 0),
    ("zope.interface==6.1", [("zope-interface", "6.1")], 0),
    ("Django[postgres]==5.0", [("django", "5.0")], 0),
    ("numpy == 2.0", [("numpy", "2.0")], 0),
    ("flask==3.0 # reviewed", [("flask", "3.0")], 0),
    ("pytest==8.0 ; python_version > '3.8'", [("pytest", "8.0")], 0),
    ("urllib3==2.0rc1", [("urllib3", "2.0rc1")], 0),
    ("a-b.c==1.0+local", [("a-b-c", "1.0+local")], 0),
    ("ABC==0", [("abc", "0")], 0),
    ("# only a comment", [], 0),
    ("", [], 0),
    ("   ", [], 0),
    ("-r requirements-dev.txt", [], 0),
    ("-e .", [], 0),
    ("-c constraints.txt", [], 0),
    ("requests", [], 1),
    ("requests>=2", [], 1),
    ("requests~=2.0", [], 1),
    ("requests!=2.0", [], 1),
    ("requests<3", [], 1),
    ("requests>2", [], 1),
    ("git+https://github.com/a/b", [], 1),
    ("./local-package", [], 1),
    ("https://example.com/package.whl", [], 1),
]


@pytest.mark.parametrize(("line", "expected", "skipped"), REQUIREMENT_CASES)
def test_requirements_line_contract(line, expected, skipped):
    parsed = parse_requirements_txt(line)
    assert [(item.name, item.version) for item in parsed.components] == expected
    assert parsed.skipped_unpinned == skipped


NPM_CASES = [
    ("1.2.3", "1.2.3"),
    ("^1.2.3", "1.2.3"),
    ("~2.0.1", "2.0.1"),
    (">=3.0.0", "3.0.0"),
    ("<4.0.0", "4.0.0"),
    ("1.2.3-beta.1", "1.2.3-beta.1"),
    ("1.2.3+build.4", "1.2.3+build.4"),
    ("  5.1.0  ", "5.1.0"),
    ("0.0.1", "0.0.1"),
    ("10.20.30", "10.20.30"),
    ("", None),
    ("*", None),
    ("latest", None),
    ("workspace:*", None),
    ("file:../local", None),
    ("git+https://github.com/a/b", None),
    ("https://example.com/archive.tgz", None),
    (None, None),
    (42, None),
    (True, None),
]


@pytest.mark.parametrize(("spec", "version"), NPM_CASES)
def test_npm_dependency_baseline_contract(spec, version):
    manifest = json.dumps({"dependencies": {"sample": spec}})
    parsed = parse_package_json(manifest)
    assert [(item.name, item.version) for item in parsed.components] == (
        [("sample", version)] if version is not None else []
    )
    assert parsed.skipped_unpinned == (version is None)


SEVERITY_CASES = [
    ("CRITICAL", "CRITICAL"),
    ("HIGH", "HIGH"),
    ("MEDIUM", "MEDIUM"),
    ("LOW", "LOW"),
    ("UNKNOWN", "UNKNOWN"),
    ("MODERATE", "MEDIUM"),
    ("critical", "CRITICAL"),
    (" high ", "HIGH"),
    (" moderate ", "MEDIUM"),
    ("low", "LOW"),
    ("SEVERE", "UNKNOWN"),
    ("", "UNKNOWN"),
    (None, "UNKNOWN"),
    (1, "UNKNOWN"),
    ([], "UNKNOWN"),
]


@pytest.mark.parametrize(("raw", "expected"), SEVERITY_CASES)
def test_severity_from_upstream_record(raw, expected):
    assert normalize_severity({"database_specific": {"severity": raw}}) == expected


VULNERABILITY_CASES = [
    ({"id": "OSV-1"}, "OSV-1", "UNKNOWN"),
    ({"id": "OSV-2", "aliases": ["CVE-2024-1"]}, "CVE-2024-1", "UNKNOWN"),
    ({"id": "GHSA-1", "aliases": ["GHSA-2", "CVE-2024-2"]}, "CVE-2024-2", "UNKNOWN"),
    ({"id": "GHSA-3", "aliases": ["cve-2024-3"]}, "cve-2024-3", "UNKNOWN"),
    ({"id": "OSV-4", "database_specific": {"severity": "CRITICAL"}}, "OSV-4", "CRITICAL"),
    ({"id": "OSV-5", "database_specific": {"severity": "HIGH"}}, "OSV-5", "HIGH"),
    ({"id": "OSV-6", "database_specific": {"severity": "MODERATE"}}, "OSV-6", "MEDIUM"),
    ({"id": "OSV-7", "database_specific": {"severity": "LOW"}}, "OSV-7", "LOW"),
    ({"id": "OSV-8", "database_specific": {"severity": "unknown"}}, "OSV-8", "UNKNOWN"),
    ({"id": "OSV-9", "summary": "  Ringkasan  "}, "OSV-9", "UNKNOWN"),
    ({"id": "OSV-10", "details": "  Detail  "}, "OSV-10", "UNKNOWN"),
    ({"id": "OSV-11", "aliases": [3, "CVE-2024-11"]}, "CVE-2024-11", "UNKNOWN"),
    ({"id": "OSV-12", "withdrawn": "2024-01-01"}, None, None),
    ({"id": None}, None, None),
    ({"aliases": ["GHSA-only"]}, None, None),
]


@pytest.mark.parametrize(("record", "identifier", "severity"), VULNERABILITY_CASES)
def test_vulnerability_record_contract(record, identifier, severity):
    result = build_vulnerabilities([record])
    assert [(item.cve_id, item.severity) for item in result] == (
        [(identifier, severity)] if identifier is not None else []
    )


DRIFT_CASES = [
    (None, {"a": "1"}, []),
    ({}, {}, []),
    ({}, {"a": "1"}, [("added", "a")]),
    ({"a": "1"}, {}, [("removed", "a")]),
    ({"a": "1"}, {"a": "2"}, [("changed", "a")]),
    ({"a": "1"}, {"a": "1"}, []),
    ({"a": "1"}, {"a": "1", "b": "2"}, [("added", "b")]),
    ({"a": "1", "b": "2"}, {"a": "1"}, [("removed", "b")]),
    ({"a": "1", "b": "2"}, {"a": "2", "b": "2"}, [("changed", "a")]),
    ({"b": "1", "a": "1"}, {}, [("removed", "a"), ("removed", "b")]),
    ({}, {"b": "1", "a": "1"}, [("added", "a"), ("added", "b")]),
    ({"a": "1"}, {"b": "1"}, [("removed", "a"), ("added", "b")]),
    (
        {"a": "1", "c": "3"},
        {"b": "2", "c": "4"},
        [("removed", "a"), ("added", "b"), ("changed", "c")],
    ),
    ({"pkg": "1.0"}, {"pkg": "1.0.0"}, [("changed", "pkg")]),
    ({"Pkg": "1", "pkg": "1"}, {"pkg": "1"}, [("removed", "Pkg")]),
]


@pytest.mark.parametrize(("previous", "current", "events"), DRIFT_CASES)
def test_drift_event_contract(previous, current, events):
    result = calculate_drift(previous, current)
    assert [(item["type"], item["component_name"]) for item in result] == events


RISK_CASES = [
    (False, 0, 0, False, "NOT_SCANNED"),
    (False, 1, 1, True, "NOT_SCANNED"),
    (True, 1, 1, False, "CRITICAL"),
    (True, 2, 0, True, "CRITICAL"),
    (True, 0, 1, False, "WARNING"),
    (True, 0, 0, True, "WARNING"),
    (True, 0, 2, True, "WARNING"),
    (True, 0, 0, False, "HEALTHY"),
]


@pytest.mark.parametrize(
    ("scanned", "critical", "vulnerabilities", "drift", "expected"), RISK_CASES
)
def test_project_risk_contract(scanned, critical, vulnerabilities, drift, expected):
    assert risk_status(scanned, critical, vulnerabilities, drift) == expected


VALID_EMAILS = [
    ("user@example.com", "user@example.com"),
    (" USER@EXAMPLE.COM ", "user@example.com"),
    ("a+b@example.com", "a+b@example.com"),
    ("first.last@sub.example.org", "first.last@sub.example.org"),
    ("x@a.id", "x@a.id"),
]
INVALID_EMAILS = ["", "plainaddress", "@example.com", "user@", "user@example"]
VALID_PASSWORDS = ["123456", "a" * 72]
INVALID_PASSWORDS = ["12345", "a" * 73, "é" * 37]


@pytest.mark.parametrize(("raw", "expected"), VALID_EMAILS)
def test_email_normalization_contract(raw, expected):
    assert validate_email(raw) == expected


@pytest.mark.parametrize("raw", INVALID_EMAILS)
def test_email_rejection_contract(raw):
    with pytest.raises(ValueError):
        validate_email(raw)


@pytest.mark.parametrize("raw", VALID_PASSWORDS)
def test_password_acceptance_contract(raw):
    assert validate_password(raw) == raw


@pytest.mark.parametrize("raw", INVALID_PASSWORDS)
def test_password_byte_limit_contract(raw):
    with pytest.raises(ValueError):
        validate_password(raw)


TOKEN_CASES = [
    "valid",
    "expired",
    "wrong-secret",
    "missing-exp",
    "missing-sub",
    "missing-iat",
    "wrong-algorithm",
    "malformed",
]


@pytest.mark.parametrize("case", TOKEN_CASES)
def test_jwt_validation_contract(case):
    now = datetime.now(timezone.utc)
    claims = {"sub": "user-1", "iat": now, "exp": now + timedelta(minutes=5)}
    if case == "valid":
        assert decode_token(issue_token("user-1", SECRET, 5), SECRET) == "user-1"
        return
    if case == "expired":
        token = issue_token("user-1", SECRET, -1)
    elif case == "wrong-secret":
        token = jwt.encode(
            claims, "different-secret-with-at-least-thirty-two-characters", algorithm="HS256"
        )
    elif case.startswith("missing-"):
        claims.pop(case.removeprefix("missing-"))
        token = jwt.encode(claims, SECRET, algorithm="HS256")
    elif case == "wrong-algorithm":
        token = jwt.encode(claims, SECRET * 2, algorithm="HS512")
    else:
        token = "malformed-token"
    with pytest.raises(jwt.InvalidTokenError):
        decode_token(token, SECRET)
