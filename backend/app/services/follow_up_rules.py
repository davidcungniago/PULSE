from hashlib import sha256
from json import dumps
from typing import Literal

FollowUpStatus = Literal["NEW", "IN_PROGRESS", "DONE"]
VerificationStatus = Literal["WAITING", "NO_PACKAGES", "STILL_DETECTED", "NOT_DETECTED"]


def finding_keys(findings: list[dict[str, str]]) -> set[tuple[str, str, str]]:
    return {(f["ecosystem"], f["name"], f["cve_id"]) for f in findings}


def fingerprint(findings: list[dict[str, str]]) -> str:
    return sha256(dumps(sorted(finding_keys(findings))).encode()).hexdigest()


def verify(
    original: list[dict[str, str]], latest: list[dict[str, str]], checked: int
) -> tuple[VerificationStatus, int]:
    if not checked:
        return "NO_PACKAGES", 0
    remaining = len(finding_keys(original) & finding_keys(latest))
    return ("STILL_DETECTED" if remaining else "NOT_DETECTED"), remaining


def next_status(current: str) -> FollowUpStatus | None:
    return {"NEW": "IN_PROGRESS", "IN_PROGRESS": "DONE"}.get(current)
