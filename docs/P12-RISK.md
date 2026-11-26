# P12 — Identifikasi risiko pada log

## Risiko yang dipilih

**Fitur:** autentikasi dan pemindaian repositori melalui API FastAPI.

**Pemicu:** request gagal atau exception saat aplikasi berjalan, lalu server mencatat URL, header, body, atau detail exception secara mentah untuk membantu diagnosis.

**Data dan akses yang dapat terpapar:** header `Authorization` dapat memuat JWT yang memberi akses ke proyek pengguna sampai token kedaluwarsa. Body registrasi/login dapat memuat email dan kata sandi. URL dan query dapat memuat identitas repositori atau parameter lain. Orang yang dapat membaca log server, artifact CI, atau tiket insiden berisi log mentah berpotensi memperoleh data tersebut.

## Mitigasi yang sudah diterapkan

Middleware di `backend/app/main.py` mencatat hanya `RequestId`, metode HTTP dari daftar yang diizinkan, pola rute, status, dan durasi. `backend/app/services/safe_logging.py` membentuk record JSON dari lima nilai tersebut. Request ID dibuat oleh server dan dikirim kembali melalui `X-Request-ID`; nilai header dari klien tidak dipercaya. Uvicorn dijalankan dengan `--no-access-log` pada deployment. Respons untuk exception tak terduga memakai pesan umum berbahasa Indonesia.

Tes `test_safe_log_omits_payload_headers_query_and_exception` dalam `backend/tests/test_security_regression.py` memakai token, query, body, dan exception sintetis lalu memeriksa semuanya tidak muncul di log maupun respons. Pengujian tidak memakai kredensial nyata. Cara menelusuri kesalahan tanpa mencetak data sensitif tersedia di `docs/SAFE-LOGS.md`.

Pada 27 November 2026, perintah `python -m pytest tests/test_security_regression.py -q -p no:cacheprovider` dijalankan dari `backend/` memakai virtualenv sementara; hasilnya **25 passed, 1 warning in 6.44s**. Peringatan berasal dari deprecation Starlette/httpx dan tidak menggagalkan tes.

## Risiko tersisa dan tindakan

Middleware aplikasi tidak mengendalikan log Caddy, Docker, AWS Systems Manager, SMTP, atau layanan pihak ketiga. Operator harus meninjau konfigurasi log masing-masing, membatasi akses log, dan tidak menyalin `.env`, token, body request, atau dump container ke issue GitHub. Jika log tetap perlu dibagikan, gunakan request ID dan metadata rute/status setelah pemeriksaan manual. Log yang sudah terlanjur berisi kredensial memerlukan pencabutan atau rotasi kredensial terkait serta pembatasan akses pada salinan log.
