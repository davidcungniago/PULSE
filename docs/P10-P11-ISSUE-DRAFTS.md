# Draf issue P10–P11

Repo tujuan: `davidcungniago/PULSE`. Draf ini belum menjadi issue GitHub. Buat issue hanya setelah izin tulis tersedia; jangan menandai issue selesai sebelum perbaikan dan retest tercatat.

## Bug 1 — URL detail tidak berubah saat navigasi

**Reproduksi:** Pada demo P9 buka daftar proyek, pilih proyek, lalu buka hasil pemindaian. Muat ulang halaman detail.

**Terjadi:** Sebelum perbaikan, URL tetap `#/projects` dan refresh kembali ke daftar proyek. **Harapan:** URL mencerminkan dashboard/hasil pemindaian dan deep link bertahan saat refresh.

**Bukti:** `docs/screenshots/p10-navigation-deep-link-fixed.yml`. **Status:** diperbaiki dengan `GoRouter.optionURLReflectsImperativeAPIs = true`, diuji di `test/routes/app_router_test.dart`, dan telah diretest pada VPS lama. Sertakan commit dan URL run CI sebelum menutup issue.

## Bug 2 — Halaman rute tidak dikenal berbahasa Inggris dan aksi Home gagal

**Reproduksi:** Kunjungi rute hash yang tidak dikenal pada aplikasi web, lalu tekan `Home`. **Terjadi:** `Page Not Found`/`Home` berbahasa Inggris dan aksi tidak memulihkan navigasi. **Harapan:** teks Indonesia dan kembali ke login/daftar proyek sesuai sesi.

**Bukti:** `docs/screenshots/p10-unknown-route-english.png`. **Selesai jika:** router, tes, dan retest live menunjukkan rute pemulihan bekerja.

## Bug 3 — Tombol ikon tanpa nama aksesibilitas

**Reproduksi:** Buka daftar proyek dan dashboard dengan pembaca layar atau snapshot semantik. **Terjadi:** tombol profil dan notifikasi tidak memiliki nama. **Harapan:** label aksesibilitas Indonesia yang menjelaskan aksi.

**Bukti:** `docs/screenshots/p10-unlabeled-controls.yml`. **Selesai jika:** tes semantik dan retest UI lulus.

## Bug 4 — Request proyek terkirim sebelum autentikasi

**Reproduksi:** Hapus sesi lalu buka `/pulse/`; bandingkan dengan membuka `#/login` langsung. Ulangi setelah logout. **Terjadi:** dua `GET /api/projects` mendapat 401 sebelum login, dan request serupa muncul saat logout. **Harapan:** data proyek hanya diminta setelah sesi valid.

**Bukti:** `docs/screenshots/p10-unauth-project-requests.txt`. **Selesai jika:** tes provider/router dan rekaman jaringan live tidak lagi menunjukkan request tersebut.

## Bug 5 — Catatan Radar terbaca oleh akun lain pada browser sama

**Reproduksi:** Akun A menambah catatan Radar, logout, lalu akun B login pada browser yang sama. **Terjadi:** akun B melihat catatan A. **Harapan:** setiap akun melihat data Radar miliknya saja.

**Bukti:** `docs/screenshots/p10-watchlist-cross-account.yml`. **Status:** isolasi penyimpanan per ID pengguna dan tes dua akun sudah ada di kode; retest deployment live masih perlu sebelum issue ditutup. Data lama tanpa pemilik tidak ditampilkan.

## Bug 6 — URL repositori Radar dengan `.git/` lolos sebagai duplikat

**Reproduksi:** Tambah `https://github.com/expressjs/express`, lalu tambah `https://github.com/expressjs/express.git/`. **Terjadi:** dua entri Radar. **Harapan:** URL canonical sama dan entri kedua ditolak dengan pesan Indonesia.

**Bukti:** `docs/screenshots/p10-watchlist-duplicate-url.yml`. **Selesai jika:** normalisasi URL, tes varian `.git`/garis miring, dan retest live lulus.

## Bug 7 — Label kontrol sistem masih berbahasa Inggris

**Reproduksi:** Buka modal dan halaman dengan tombol kembali memakai pembaca layar. **Terjadi:** label `Dismiss` dan `Back`. **Harapan:** label semantik Indonesia.

**Bukti:** `docs/screenshots/p10-untranslated-system-controls.yml`. **Selesai jika:** lokalisasi Material dan tes semantik menampilkan label Indonesia.

## Peningkatan 8 — Sediakan APK demo yang dapat dipasang

**Kebutuhan:** Reviewer perlu menguji aplikasi di Android tanpa Play Store. **Selesai jika:** build APK sukses, checksum dan versi dicatat, file artifact dapat diunduh, dan `API_BASE_URL` menunjuk ke backend HTTPS yang benar. APK demo harus dibedakan dari paket rilis bertanda tangan produksi.

## Peningkatan 9 — CI memblokir deploy ketika tes gagal

**Kebutuhan:** Perubahan di `v1.0_dev` diuji sebelum naik ke rilis. **Selesai jika:** workflow menjalankan analisis, tes, build, lalu deploy hanya ketika seluruh gate lulus; run gagal menunjukkan job deploy skipped, run hijau menghasilkan build dan URL live. Secret deployment tidak tampil di log.

## Peningkatan 10 — Bukti 200 unit test murni

**Kebutuhan:** P11 meminta 200 unit test. **Selesai jika:** minimal 200 tes fungsi/model/notifier yang benar-benar terisolasi lulus, terpisah dari widget/API/integration test; laporan CI menghitung keduanya secara transparan dan menyimpan bukti run merah/hijau.
