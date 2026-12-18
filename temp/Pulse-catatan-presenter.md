# Pulse | Catatan Presenter

Perkiraan waktu 6–8 menit, termasuk demo. Audiensnya dosen Rekayasa Perangkat Lunak, karyawan non-IT, dan tim IT.

## Pembukaan

“Aplikasi perusahaan biasanya memakai paket pihak ketiga. Ketika salah satu paket punya kerentanan, karyawan perlu tahu apakah temuan itu harus diteruskan. Tim IT perlu tahu aplikasi, paket, dan versi mana yang harus diperiksa. Pulse menghubungkan dua kebutuhan itu.”

## Yang sudah dibangun

Target awal adalah mengelola proyek dan repositori, memindai dependensi, menampilkan kerentanan, dan membandingkan perubahan antarpemindaian. Versi berikutnya menambahkan **Katalog Aplikasi**, **Cek Aplikasi**, **Temuan Keamanan** lintas proyek, dan **Tindak Lanjut**. Untuk katalog bersama, pengelola perlu menentukan akun IT dan akun karyawan yang berhak.

## Arsitektur

Antarmuka Flutter Web memanggil FastAPI melalui REST dengan JWT per sesi. Saat tombol Pindai ditekan, backend membaca manifest yang didukung dari GitHub publik, mencocokkan paket dan versi dengan OSV.dev, lalu menyimpan hasil di SQLite. Layar menampilkan hasil terakhir dan perubahan sejak pemindaian sebelumnya.

## Demo

1. Masuk menggunakan akun demo yang sudah disiapkan dan buka proyek dengan aset GitHub publik yang pernah diuji.
2. Jika akun dan aset katalog sudah dikonfigurasi, buka **Katalog aplikasi** dan pilih aset tersebut. Jika belum, gunakan **Cek aplikasi** dari Pusat Pemantauan dan pilih aset milik akun demo.
3. Tekan **Pindai sekarang**. Tunjukkan status proses dan hasilnya. Jika ada temuan, pilih **Laporkan ke IT**, lalu buka **Tindak lanjut**.
4. Untuk memperagakan satu kondisi gagal, buka **Kelola aset → Tambah aset** dan masukkan `https://example.com/demo/repo`. Tunjukkan bahwa URL ditolak, lalu kembali ke daftar aset. Gunakan `https://github.com/expressjs/express` sebagai repo contoh yang pernah dipindai. Isi repo dan temuan OSV dapat berubah.
5. Bila akses GitHub atau OSV sedang terganggu, buka hasil pemindaian yang sudah disimpan dan sebutkan bahwa yang terlihat adalah hasil scan sebelumnya.

## Pengujian dan UAT

Catatan verifikasi versi lokal mencatat 274 tes backend dan 127 tes Flutter lulus. Temuan teknis yang dapat dijelaskan adalah sesi logout dulu hanya dihapus dari perangkat. Sekarang logout mencabut token sesi tersebut di server. Dalam uji ulang, token yang dicabut mendapat HTTP 401 dan sesi lain masih mendapat HTTP 200.

UAT karyawan non-IT masih perlu didokumentasikan. Tanyakan kepada satu calon pengguna apakah ia bisa memilih aplikasi, menjelaskan arti hasil, dan menemukan cara melapor tanpa bantuan. Catat perannya, skenario, satu temuan, dan tindak lanjut berdasarkan percobaan yang benar-benar terjadi.

## Tautan

- Demo publik: https://pulse-demo.duckdns.org/pulse/
- Preview lokal dengan fitur terbaru: http://localhost:8080/
- Repository: https://github.com/davidcungniago/PULSE

Versi demo saat ini memeriksa versi paket yang bisa dibaca dari manifest yang didukung di repositori GitHub publik. Hasil tanpa temuan berlaku untuk paket yang diperiksa.
