# 🔍 Pulse

### Continuous Supply Chain Integrity Monitor — Mobile Companion

## Instalasi ulang dari fresh clone dan akses demo

Panduan berikut adalah jalur utama untuk reviewer. Jangan menyalin `.env`, virtualenv, database, atau folder `build` dari instalasi lama. Gunakan terminal PowerShell terpisah untuk backend dan frontend. Versi verifikasi deployment: Flutter 3.47.5 / Dart 3.13.4, Python 3.12. Git dan akses unduhan dependency diperlukan.

### Demo online P9

Pada 27 November 2026, aplikasi berjalan di **https://pulse-demo.duckdns.org/pulse/** dengan API health di **https://pulse-demo.duckdns.org/health**. [Screenshot login pada domain baru](docs/screenshots/p9-duckdns-live-login.png) dan bukti alur P9 sebelumnya tersedia untuk [proyek](docs/screenshots/p9-live-project-created.png), [aset](docs/screenshots/p9-live-asset-created.png), serta [hasil pemindaian](docs/screenshots/p9-live-scan-result.png). Daftar akun sendiri melalui tombol **Daftar**; tidak ada akun/password bersama. DuckDNS memperbarui IP publik EC2 tiap lima menit tanpa Elastic IP. Alamat lama `nip.io` tidak lagi menjadi hostname yang dilayani Caddy.

Server memakai Amazon Linux 2023, Docker, dan Caddy. Build frontend untuk path publik ini memakai `flutter build web --no-wasm-dry-run --base-href /pulse/` tanpa `API_BASE_URL` sehingga API memakai origin yang sama. Pada server, simpan `PULSE_DOMAIN` dan `JWT_SECRET` stabil di `/opt/pulse/.env` dengan izin `600`, kemudian jalankan dari `/opt/pulse`:

```sh
docker compose --env-file /opt/pulse/.env -f deploy/compose.yml -p pulse-live config --quiet
docker compose --env-file /opt/pulse/.env -f deploy/compose.yml -p pulse-live up -d --build
docker compose --env-file /opt/pulse/.env -f deploy/compose.yml -p pulse-live ps
```

### Domain DuckDNS gratis

Domain `pulse-demo.duckdns.org` sudah aktif. Pada 27 November 2026 DNS publik menunjuk ke IP EC2, aplikasi memberi HTTP 200 dengan TLS valid, dan `/health` memberi `{"status":"ok"}`. DuckDNS tidak memerlukan Elastic IP; layanan updater pada `deploy/compose.yml` memperbarui alamat IPv4 publik setiap lima menit. VPS EC2 tetap menggunakan kredit/biaya AWS. Token DuckDNS adalah rahasia: jangan kirim melalui chat, terminal bersama, log, atau Git.

Setelah paket `deploy/` terbaru tersedia di `/opt/pulse`, buka AWS Systems Manager Session Manager ke instance Pulse. Dalam sesi server, edit `/opt/pulse/.env` tanpa mencetak isinya. Ubah `PULSE_DOMAIN` menjadi `pulse-demo.duckdns.org` dan tambahkan `DUCKDNS_TOKEN` dari dashboard DuckDNS; pertahankan `JWT_SECRET` lama. Batasi izin file dengan `chmod 600 /opt/pulse/.env`. Jangan membuat `.env` dari `deploy/.env.example` pada server yang sudah memiliki data karena itu akan mengganti secret yang ada.

Dari `/opt/pulse`, jalankan updater sekali untuk memastikan DuckDNS menerima token dan nama domain sebelum mengganti Caddy:

```sh
docker compose --env-file /opt/pulse/.env -f deploy/compose.yml -p pulse-live --profile duckdns run --rm duckdns python /app/duckdns_updater.py --once
docker compose --env-file /opt/pulse/.env -f deploy/compose.yml -p pulse-live --profile duckdns config --quiet
docker compose --env-file /opt/pulse/.env -f deploy/compose.yml -p pulse-live --profile duckdns up -d
docker compose --env-file /opt/pulse/.env -f deploy/compose.yml -p pulse-live --profile duckdns ps
```

Output updater yang berhasil hanya `Pembaruan DuckDNS berhasil.`. Pastikan DNS mengarah ke IP publik instance, lalu uji `https://pulse-demo.duckdns.org/pulse/` dan `https://pulse-demo.duckdns.org/health`. Caddy menerbitkan sertifikat HTTPS otomatis setelah DNS benar dan port 80/443 dapat diakses. Backend menerima origin baru melalui `PULSE_DOMAIN`. Jangan menjalankan `docker compose down -v` karena volume menyimpan database dan sertifikat. Jika tes hostname baru belum lulus, kembalikan `PULSE_DOMAIN` lama di `.env` dan jalankan ulang `up -d` tanpa menghapus volume. Setelah instance berhenti dan dimulai kembali, updater akan mengarahkan DNS ke IP publik baru pada siklus berikutnya.

Paket server hanya perlu `backend/app`, `backend/alembic`, `backend/alembic.ini`, `backend/requirements.txt`, `backend/Dockerfile`, `backend/.dockerignore`, `deploy/`, dan hasil `build/web`. Jangan unggah `.env`, database, virtualenv, atau `.git`. Untuk rincian verifikasi dan pekerjaan P10–P11 yang belum selesai, lihat [catatan deployment](docs/P9-P11.md).

```powershell
git clone https://github.com/davidcungniago/PULSE.git
cd PULSE
git rev-parse HEAD
python -m venv backend/.venv
backend/.venv/Scripts/python.exe -m pip install -r backend/requirements-dev.txt
flutter pub get --enforce-lockfile
```

Jika perubahan review belum digabungkan, clone branch PR memakai `git clone --branch NAMA_BRANCH https://github.com/davidcungniago/PULSE.git`. Catat SHA yang diuji; clone branch utama tidak otomatis berisi perubahan lokal yang belum di-push.

### Run backend dan migrasi SQLite kosong

Dari folder `backend`, terminal pertama:

```powershell
cd backend
$env:DATABASE_URL = 'sqlite:///./pulse.db'
$env:JWT_SECRET = [guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N')
$env:CORS_ORIGINS = 'http://localhost:8080,http://127.0.0.1:8080'
$env:CORS_ORIGIN_REGEX = ''
.venv/Scripts/python.exe -m alembic upgrade head
.venv/Scripts/python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8000 --no-access-log
```

Kunci acak di atas hanya untuk demo terminal. Untuk deployment, simpan `JWT_SECRET` stabil (minimal 32 karakter) di secret manager/environment; jangan mencetak atau memasukkannya ke Git. Mengganti kunci membuat token lama tidak berlaku. Konfigurasi opsional ada di `backend/.env.example`; isi secara lokal, jangan commit `.env`. Database baru kosong; buat akun melalui **Daftar**, bukan memakai password bersama. Seed opsional membutuhkan `DEMO_PASSWORD` dari environment.

Akses API: `http://127.0.0.1:8000/health` dan dokumentasi `http://127.0.0.1:8000/docs`.

### Run Flutter, build, dan deploy demo lokal

Dari root repo, terminal kedua:

```powershell
flutter run -d chrome --web-port 8080 --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Untuk menguji hasil build release, hentikan proses Flutter tadi dengan Ctrl+C, lalu:

```powershell
flutter build web --no-wasm-dry-run --dart-define=API_BASE_URL=http://127.0.0.1:8000
backend/.venv/Scripts/python.exe -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

Buka `http://127.0.0.1:8080`. Backend harus tetap berjalan. Demo: daftar akun → buat proyek → tambah `https://github.com/expressjs/express` → muat ulang → pindai → lihat hasil/dashboard. Scan memerlukan akses GitHub dan OSV. SMTP opsional; tanpa konfigurasi, alert dicatat gagal terkirim dan scan tetap tersimpan. Kamera membutuhkan izin browser dan localhost/HTTPS.

Android emulator memakai `--dart-define=API_BASE_URL=http://10.0.2.2:8000`. Untuk perangkat fisik/hosting, gunakan URL API yang dapat dijangkau perangkat dan HTTPS. `API_BASE_URL` tertanam saat build: perubahan URL memerlukan build ulang. Server Python di atas hanya untuk demo lokal, bukan server produksi. Hosting publik membutuhkan HTTPS, reverse proxy, pembatasan request/rate, origin CORS eksplisit, backup database, dan secret deployment; tidak otomatis dipublikasikan oleh workflow repo.

Paket web dapat dibuat dengan `Compress-Archive -Path build/web/* -DestinationPath pulse-web-demo.zip`. Paket ini hanya frontend, tanpa database/backend/secret; harus dilayani melalui HTTP(S), bukan membuka `index.html` sebagai file. Hapus/timpa paket lama hanya setelah memastikan targetnya benar.

### Semua tes dan pemeriksaan

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test --concurrency=1 --reporter expanded
backend/.venv/Scripts/python.exe -m ruff format --check backend/app backend/tests backend/scripts backend/alembic
backend/.venv/Scripts/python.exe -m ruff check backend/app backend/tests backend/scripts
cd backend
.venv/Scripts/python.exe -m pytest -q -p no:cacheprovider
```

Unit/API test menggunakan database in-memory dan fake client, tanpa jaringan eksternal. Jalankan setiap perintah sampai exit code 0; jangan menyimpulkan semua tes lulus dari build saja. Output, temuan security, dan batas verifikasi dicatat di [laporan verifikasi](docs/SECURITY-VERIFICATION.md). Contoh log aman dan troubleshooting tersedia di [panduan log](docs/SAFE-LOGS.md).

### Docker lokal: pilih SQLite atau PostgreSQL

Docker Desktop harus berjalan. Jalankan dari root repo; variabel berikut hanya berlaku untuk terminal ini. `COMPOSE_DISABLE_ENV_FILE` mencegah Compose membaca file `.env` otomatis.

```powershell
$env:COMPOSE_DISABLE_ENV_FILE = '1'
$env:JWT_SECRET = [guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N')
docker compose -p pulse-demo config --quiet
docker compose -p pulse-demo up -d --build backend
docker compose -p pulse-demo ps
```

Migrasi dijalankan sebelum API mulai. SQLite tersimpan di named volume `pulse-demo_pulse_sqlite`, bukan writable layer container. API hanya diekspos pada localhost:8000. Untuk PostgreSQL, hentikan service SQLite dahulu (jangan jalankan kedua API pada port sama):

```powershell
docker compose -p pulse-demo stop backend
$env:POSTGRES_PASSWORD = [guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N')
docker compose -p pulse-demo --profile postgres up -d --build db backend-postgres
docker compose -p pulse-demo --profile postgres ps
```

Simpan password PostgreSQL yang sama untuk volume yang sudah ada; mengganti environment tidak mengubah password database lama. Gunakan nilai hex untuk contoh URL koneksi ini. Port PostgreSQL tidak dipublikasikan ke host. Jangan gunakan `down -v` karena menghapus data. Untuk berhenti tanpa menghapus data: `docker compose -p pulse-demo --profile postgres stop`.

### Pull request

Workflow `.github/workflows/verify.yml` menjalankan tes/analyzer/build pada PR dan menyediakan artifact web lokal. Workflow baru bukan bukti CI lulus sampai benar-benar dijalankan GitHub. Setelah Anda commit dan push branch, buat PR melalui GitHub dengan target branch yang sesuai, isi template, dan lampirkan SHA/output verifikasi. PR aktual tidak dapat dibuat untuk perubahan yang masih hanya ada di working tree. Jangan unggah `.env`, database, token, atau log mentah yang memuat kredensial.

**Aplikasi mobile pendamping bagi developer dan security engineer untuk memantau risiko rantai pasok perangkat lunak (SBOM & CVE) kapan pun, dari genggaman.**

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B.svg)](https://flutter.dev/)
[![Python](https://img.shields.io/badge/Python-3.11%2B-blue.svg)](https://www.python.org/)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.110-009688.svg)](https://fastapi.tiangolo.com/)
[![Docker](https://img.shields.io/badge/Docker-Ready-2496ED.svg)](https://www.docker.com/)

---

## 📖 Daftar Isi

- [Deskripsi Masalah](#-deskripsi-masalah)
- [Profil Target Pengguna](#-profil-target-pengguna)
- [Manfaat Aplikasi](#-manfaat-aplikasi)
- [Fitur Inti (MVP)](#-fitur-inti-mvp)
- [Fitur yang Tidak Dikerjakan](#-fitur-yang-tidak-dikerjakan)
- [Kriteria Keberhasilan](#-kriteria-keberhasilan)
- [Arsitektur](#-arsitektur)
- [Struktur Repository](#-struktur-repository)
- [Tech Stack](#-tech-stack)
- [Memulai](#-memulai)
- [Cara Pakai](#-cara-pakai)
- [Lisensi](#-lisensi)
- [Kontak](#-kontak)

---

## 🧩 Deskripsi Masalah

Serangan siber modern semakin sering menyasar **rantai pasok perangkat lunak (software supply chain)**, bukan aplikasi secara langsung. Insiden seperti SolarWinds (2020), Log4Shell (2021), event-stream (2018), dan XZ Utils (2024) menunjukkan pola yang sama: sebuah komponen/dependency yang dipercaya disusupi, dan organisasi baru sadar setelah dampaknya meluas.

Masalah intinya:

- Developer dan security engineer sering **tidak tahu secara real-time** apakah ada CVE kritis baru yang mempengaruhi proyek mereka, karena mereka harus membuka dashboard/tool secara manual di laptop.
- Ketika ada **dependensi baru yang muncul tanpa tercatat** (potensi supply chain attack) atau CVE kritis dipublikasikan, tidak ada cara cepat untuk mengetahuinya saat sedang tidak di depan komputer.
- Tools SBOM/CVE yang ada (Syft, Grype, Snyk, Dependabot) semuanya berbasis web/CLI — tidak ada cara ringan untuk memantau status keamanan proyek dari HP saat bepergian, di sela rapat, atau di luar jam kerja.

## 👤 Profil Target Pengguna

**Persona utama: Developer / Security Engineer sebagai "on-the-go monitor"**

- Sudah punya alat utama (dashboard web/CI-CD) untuk kerja detail sehari-hari.
- Butuh **companion app di HP** untuk cek cepat: "apakah project saya aman hari ini?", tanpa perlu membuka laptop.
- Ingin memicu scan manual dan melihat notifikasi/alert penting langsung dari genggaman, bukan melakukan analisis mendalam di mobile.
- Terbiasa dengan UI mobile modern: list, card, badge status, form sederhana — bukan visualisasi kompleks (graf interaktif, dashboard multi-panel).

Pulse versi mobile **tidak** menyasar CISO/auditor yang butuh laporan kepatuhan mendalam (PDF/SARIF) sebagai pengguna utama — itu tetap relevan untuk versi web/dashboard di masa depan, tapi bukan fokus rilis pertama ini.

## 💡 Manfaat Aplikasi

- **Visibilitas cepat**: developer bisa tahu status risiko semua project dalam hitungan detik, dari HP.
- **Deteksi dini tanpa harus standby di laptop**: alert dikirim begitu ada CVE kritis baru atau drift dependensi mencurigakan.
- **Kontrol manual, bukan otomatis membabi buta**: scan hanya berjalan saat pengguna menekan tombol, sehingga pengguna tetap punya kendali penuh dan biaya API eksternal (OSV.dev) tetap terkendali.
- **Onboarding ringan**: tidak perlu setup rumit — cukup tambahkan repo, tekan scan, lihat hasil.

## ✨ Fitur Inti (MVP)

1. **Manajemen Proyek & Aset** — CRUD project, tambah aset berupa URL repository Git.
2. **Scan Manual** — tombol "Pindai Sekarang" memicu backend memuat dan mem-parse manifest (`requirements.txt`, `package.json`) dari repo GitHub publik, lalu mengecek CVE ke OSV.dev secara sinkron.
3. **Daftar Risiko per Komponen** — tabel flat berisi nama komponen, versi, lisensi, dan severity CVE tertinggi.
4. **Drift Detection Sederhana** — bandingkan hasil scan terbaru dengan scan sebelumnya per aset; tandai komponen yang baru muncul, hilang, atau berubah versi.
5. **Dashboard Ringkas** — jumlah aset, jumlah komponen, jumlah CVE kritis, aset dengan drift terbaru.
6. **Alert Satu Channel (Email)** — kirim notifikasi saat scan menemukan CVE kritis baru atau drift.
7. **Autentikasi Sederhana** — login single-user/JWT dasar (tanpa role-based access kompleks di MVP).

> **Catatan keterbatasan pemindaian:** scan tidak memakai Syft, melainkan mem-parse manifest secara langsung. Hanya versi yang *pinned*/baseline pada manifest (`package.json`, `requirements.txt`) yang dipindai — range versi (mis. `^1.2.0`, `>=2,<3`) tidak di-resolve ke versi konkret. Karena itu field lisensi komponen ditampilkan sebagai **"Tidak diketahui"**.

### Tindak lanjut IT

Di **Cek aplikasi**, tekan **Laporkan ke IT** pada hasil yang memuat temuan. Buka ikon bendera untuk melihat antrean dan memeriksa apakah temuan yang sama masih terdeteksi setelah aset dipindai ulang. Status berjalan dari **Baru** ke **Ditangani** lalu **Selesai**. Status selesai menandai penanganan laporan. Hasil pembandingan pemindaian ditampilkan terpisah.

Jalankan `alembic upgrade head` sebelum memakai versi ini. Untuk mengirim laporan baru ke akun IT, pengelola menetapkan `IT_REVIEWER_USER_ID` ke ID akun peninjau yang sudah ada dan telah diverifikasi oleh pengelola. ID akun tersedia pada objek `User.Id` setelah masuk. Akses laporan dibatasi ke pelapor dan peninjau yang ditugaskan. Jika pengaturan ini kosong, Pulse menyimpan laporan pada antrean pribadi pelapor untuk demo. Fitur ini tidak mengirim email.

### Katalog aplikasi bersama

1. Jalankan `alembic upgrade head`. Tentukan akun pengelola lewat `IT_REVIEWER_USER_ID` dan akun karyawan lewat `CATALOG_MEMBER_USER_IDS` (daftar ID dipisahkan koma). Pengguna bisa menyalin ID sendiri dari **Profil**. Gunakan ID yang telah diverifikasi pengelola, lalu mulai ulang backend.
2. Masuk sebagai pengelola IT. Tambahkan aset GitHub publik yang aktif ke proyek milik akun IT. Beri nama yang dikenali karyawan, lalu buka **Katalog aplikasi** dari **Pusat pemantauan** dan aktifkan **Tampilkan untuk karyawan**.
3. Masuk sebagai karyawan yang terdaftar. Buka katalog, pilih aplikasi, lalu pindai. Jika ada temuan, **Laporkan ke IT** untuk meneruskannya ke antrean peninjau.

Penerbitan memberi karyawan akses ke pemindaian dan hasil terbaru aset itu. Riwayat lengkap serta perubahan proyek atau aset tetap di tangan pemilik. Menonaktifkan aset atau mengganti URL-nya juga membatalkan publikasi.

### Sesi masuk

Setiap login menerbitkan JWT dengan ID sesi unik. Tombol **Keluar** mencabut sesi yang digunakan pada perangkat tersebut. Sesi lain tetap berlaku sampai pengguna keluar atau token kedaluwarsa. Setelah migrasi `alembic upgrade head`, sesi dari versi lama perlu masuk ulang sekali.

## 🚧 Fitur yang Tidak Dikerjakan

Supaya realistis untuk diselesaikan dalam satu semester, hal-hal berikut sengaja tidak dikerjakan dulu:

- Visualisasi graf dependensi interaktif — diganti tabel flat.
- Multi-channel alert (Telegram/Slack/Discord) — hanya email di MVP.
- Integrasi NVD API dan CISA KEV feed — hanya OSV.dev.
- Export laporan PDF/SARIF/compliance report.
- Scheduled/otomatis re-scan (Celery Beat) — scan hanya manual via tombol.
- Graph database (Neo4j) — relasi dependensi disimpan flat di database relasional (SQLite/PostgreSQL).
- Role-based access control multi-role (Admin/Security Engineer/Developer/Viewer) — cukup satu jenis user login.
- Container image scanning — fokus hanya repository Git (package.json, requirements.txt, dll) di MVP.
- Dependency confusion detection & abandonware scoring — kandidat fase berikutnya jika waktu tersisa.

## ✅ Kriteria Keberhasilan

- [ ] Pengguna bisa membuat project dan menambahkan minimal satu aset (repo Git) dari aplikasi Flutter.
- [ ] Tombol "Pindai Sekarang" berhasil memicu backend mem-parse manifest dan mengembalikan daftar komponen + CVE dari OSV.dev.
- [ ] Hasil scan tersimpan permanen (tidak pernah menimpa/menghapus histori scan sebelumnya).
- [ ] Scan kedua pada aset yang sama berhasil mendeteksi dan menampilkan minimal satu jenis drift (komponen baru/hilang/berubah versi) menggunakan data uji.
- [ ] Dashboard menampilkan ringkasan yang akurat sesuai data di database (bukan hasil hardcode).
- [ ] Notifikasi email terkirim saat ditemukan CVE kritis baru pada suatu scan.
- [ ] Aplikasi Flutter menangani seluruh 6 kondisi UI wajib (loading awal, data berhasil dimuat, empty state, error state + retry, validasi form, loading saat submit) pada minimal fitur Asset Management.
- [ ] Aplikasi dapat di-build dan dijalankan end-to-end (backend dengan SQLite default, atau PostgreSQL via Docker Compose opsional; Flutter app di emulator/device) oleh orang lain mengikuti instruksi di bawah.

---

## 🏗️ Arsitektur

```
┌──────────────────────────────┐
│   FLUTTER APP (repo root)    │
│  Login · Dashboard · Assets  │
│  Scan Result · Alerts        │
└───────────────┬───────────────┘
                │ HTTPS (REST)
┌───────────────▼───────────────┐
│   BACKEND (FastAPI - Python)  │
│  Auth · Project · Asset ·     │
│  Scan (sync) · Dashboard      │
└───────────────┬───────────────┘
                │
┌───────────────▼───────────────┐
│   SQLite (default) /          │
│   PostgreSQL (opsional)       │
└────────────────────────────────┘
                │
┌───────────────▼───────────────┐
│   EXTERNAL (Gratis)           │
│   GitHub raw · OSV.dev · SMTP │
└────────────────────────────────┘
```

Detail arsitektur lengkap, skema data, dan API contract ada di [`docs/architecture/Architecture.md`](docs/architecture/Architecture.md).

Dokumentasi implementasi fitur Asset Management (state management, form, validasi, enam kondisi UI, dan prompt AI yang digunakan) ada di [`docs/P4-asset-management.md`](docs/P4-asset-management.md).

---

## 📁 Struktur Repository

Aplikasi Flutter berada di **root repository**; backend berada di folder `backend/`.

```text
PULSE/
  lib/                      # kode aplikasi Flutter (root)
    main.dart
    app.dart
    routes/
    screens/
    widgets/
    models/
    services/
    features/
      asset_management/
        data/
        application/
        presentation/
  test/
    features/
      asset_management/
  backend/                  # backend FastAPI
    app/
      api/
      core/
      models/
      schemas/
      services/
    alembic/
    tests/
    .env.example
  docs/
    architecture/
    P4-asset-management.md
  pubspec.yaml
  docker-compose.yml        # opsional (PostgreSQL)
```

---

## 🛠️ Tech Stack

**Mobile:** Flutter · Riverpod (state management) · go_router · dio

**Backend:** Python 3.11+ · FastAPI · SQLAlchemy 2.0 · Alembic · Pydantic · JWT

**Database:** SQLite (default) · PostgreSQL 16 (opsional via Docker Compose)

**Security Tools (open-source):** Manifest parsing (`requirements.txt`, `package.json` dari GitHub raw) · OSV.dev API (CVE lookup)

**DevOps:** Docker & Docker Compose (opsional, hanya untuk PostgreSQL)

---

## 🚀 Memulai

### Prasyarat

- [Python 3.11+](https://www.python.org/downloads/) (untuk menjalankan backend dengan SQLite default)
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.x) + emulator atau device
- Git
- Docker & Docker Compose — *opsional*, hanya jika ingin memakai PostgreSQL

### Backend

```bash
# 1. Clone repository
git clone https://github.com/davidcungniago/PULSE.git
cd PULSE

# 2. Siapkan environment backend (SQLite default)
cd backend
cp .env.example .env
# Isi kredensial SMTP untuk alert email (opsional untuk demo)

# 3. Install dependency lalu jalankan migrasi & seed
python -m venv .venv
# Aktifkan virtualenv dan atur JWT_SECRET sesuai panduan fresh clone di atas.
pip install -r requirements-dev.txt
alembic upgrade head
# Seed opsional: python -m app.seed (memerlukan DEMO_PASSWORD).
uvicorn app.main:app --reload --port 8000 --no-access-log

# API docs tersedia di: http://localhost:8000/docs
```

Seed membuat **satu user, satu project, dan dua asset** (repo GitHub publik) — tanpa hasil scan palsu. Jalankan "Pindai Sekarang" dari aplikasi untuk mengisi data komponen/CVE.

**Opsional — PostgreSQL via Docker Compose** (default tetap SQLite):

```bash
# Atur JWT_SECRET dan POSTGRES_PASSWORD lebih dahulu (lihat panduan Docker di atas).
docker compose --profile postgres up -d --build db backend-postgres
```

### Mobile App

Panduan integrasi API, autentikasi, notifikasi email, kamera QR, unit test, serta alur demo penilaian tersedia di [P6/P7](docs/P6-P7.md). Backend kini membutuhkan `JWT_SECRET` minimal 32 karakter dari environment. Register melalui aplikasi untuk membuat akun; seed bersifat opsional dan membutuhkan `DEMO_PASSWORD`.

```bash
# Dari root repository (aplikasi Flutter ada di root, bukan di subfolder terpisah)
flutter pub get
flutter run -d chrome --web-port 8080 --dart-define=API_BASE_URL=http://127.0.0.1:8000
# Pastikan API_BASE_URL mengarah ke backend (mis. http://10.0.2.2:8000 untuk emulator Android)
```

Untuk menghasilkan APK demo Android yang memakai API HTTPS di VPS:

```bash
flutter build apk --debug --dart-define=API_BASE_URL=https://pulse-demo.duckdns.org
```

Hasilnya berada di `build/app/outputs/flutter-apk/app-debug.apk`. Paket ini memakai tanda tangan debug dan hanya untuk pengujian; pemasangan perangkat memerlukan persetujuan instalasi dari sumber luar Play Store. Pada 27 November 2026 build lokal lulus, berukuran 179.016.587 byte dengan SHA-256 `1AFE286835F42C16A6C5C1D54D0A85EDA3FDF3347B5E7E7B59178C77BF87FADA`. Untuk hasil terbaru, hitung ulang checksum setelah build.

---

## 📘 Cara Pakai

1. **Register/Login** di aplikasi Flutter.
2. **Buat project baru**, misal "Backend E-Commerce".
3. **Tambahkan aset** — masukkan URL repository Git.
4. Tekan **"Pindai Sekarang"** — backend mem-parse manifest dan mengecek CVE.
5. Lihat **daftar komponen & CVE** dari hasil scan.
6. Scan ulang di lain waktu untuk melihat **drift** — komponen baru/hilang/berubah versi.
7. Jika ditemukan CVE kritis atau drift, kamu akan menerima **email alert** otomatis.

---

## 📄 Lisensi

Proyek ini menggunakan lisensi **MIT** — lihat file [`LICENSE`](LICENSE) untuk detail lengkap.

---

## 📬 Kontak

**Author:** David Cungniago
**Email:** david.cungniago@student.pradita.ac.id
**GitHub:** [@davidcungniago](https://github.com/davidcungniago)

> Proyek ini dikembangkan sebagai Tugas Akhir mata kuliah *Uji Penetrasi Sistem Jaringan Keamanan* dan portofolio cyber security.

---

<p align="center">Dibuat dengan 🔍 untuk keamanan rantai pasok perangkat lunak yang lebih baik.</p>
