# Langkahku

Jurnal langkah, rute, dan tidur berbahasa Indonesia dengan gaya **minimalis, tenang, dan lapang**: kartu membulat, warna lembut, dan ruang bernapas yang cukup di setiap layar.

## Login & database lokal per akun

Aplikasi tidak dapat dibuka sebelum pengguna **mendaftar atau masuk**.

- **Pendaftaran**: nama, email, dan kata sandi (minimal 6 karakter). Kata sandi disimpan sebagai **hash SHA-256 + salt acak**, bukan teks mentah.
- **Sesi**: sesi login diingat di perangkat, sehingga membuka aplikasi lagi langsung kembali ke jurnal akun yang sama. Tombol **Keluar** (di Profil atau sidebar) mengakhiri sesi tanpa menghapus data; pengguna harus masuk kembali untuk memakai aplikasi.
- **Database lokal**: `lib/data/local_database.dart` menyimpan satu berkas database JSON melalui `shared_preferences` (Android/iOS: preferensi perangkat, desktop: berkas lokal, Web: `localStorage`). Setiap akun memiliki ruang data tersendiri (`records[accountId]`), berisi rute, tidur, hidrasi, mood/energi, target, dan preferensi tema.
- **Penyimpanan otomatis**: setiap perubahan pada `AppState` otomatis ditulis ke database (debounce 180 ms) dan di-flush saat aplikasi dijeda/ditutup atau saat keluar. Saat dibuka lain kali, seluruh data lama dimuat kembali — tidak hilang. Metrik harian (jarak & hidrasi) direset otomatis hanya jika tanggal berganti, sementara riwayat tetap utuh.
- **Izolasi & cadangan**: akun berbeda tidak saling menimpa data. Ekspor/Impor JSON & CSV tetap tersedia di Profil, dan **Hapus Akun & Semua Data** menghapus akun beserta jurnalnya secara permanen.

## Empat layar + navigasi responsif

| Tab | Isi |
| --- | --- |
| **Hari Ini** | Sapaan *"Gimana langkahmu hari ini?"*, kartu saran adaptif berbasis tidur semalam & energi, metrik Jarak & Hidrasi dengan tombol `+250 ml`, check-in mood/energi, tombol utama `+ Mulai Catat Jarak`. |
| **Rute** | Mode Jalan/Lari/Sepeda, **peta OpenStreetMap/CARTO sungguhan** dengan posisi & jejak GPS perangkat, panel Jarak/Durasi/Pace, kontrol Mulai/Jeda/Selesai, Input Manual, chip tag (Teduh, Tanjakan, Rute Pagi), riwayat rute. |
| **Tidur** | Tombol 1-tap Mulai Tidur/Bangun, ringkasan tidur semalam & utang tidur mingguan dengan grafik 7 hari, chip pemicu (Kafein, Layar, Makan malam larut, Stres) & status bangun (Segar, Mengantuk, Pegal), kartu Insight 14 Hari. |
| **Profil** | Avatar & label *Mode Lokal* + *Tersimpan otomatis*, 3 statistik (Total Jarak, Rata-rata Tidur, Total Hari Tercatat), pengaturan target jarak/air/tidur, toggle pengingat jeda duduk & tema gelap, Ekspor/Impor JSON & CSV, sesi akun (Keluar / Hapus Akun), disclaimer non-medis. |

Navigasi dibuat lebih hidup dengan **indikator aktif yang meluncur halus**, ikon + label, serta dukungan **geser antar tab** (`PageView`). Pada layar lebar tersedia sidebar dengan menu animasi, kartu akun yang sedang masuk, dan tombol Keluar; pada layar sempit tersedia dock navigasi bawah melayang.

## Sistem desain

- **Palet terang**: latar `#F6F9FD`, kartu `#FFFFFF`, biru utama `#2563EB`, aksen biru muda/indigo yang lembut.
- **Palet gelap**: latar `#0E1523`, kartu `#162034`, biru `#66A6FF` (dapat diaktifkan dari Profil).
- **Bentuk**: kartu radius 18 dengan garis tipis, tombol radius 14, chip pil, tipografi `Inter`.
- **Implementasi**: `LangkahPalette` sebagai `ThemeExtension` di `lib/theme/langkah_theme.dart`, komponen bersama di `lib/widgets/ui.dart`, peta `flutter_map` (OpenStreetMap/CARTO) di `lib/widgets/route_map.dart`, grafik tidur di `lib/widgets/visuals.dart`, gerbang akun di `lib/screens/auth_screen.dart`.

## Menjalankan

Peta memakai **OpenStreetMap via tile CARTO** (`flutter_map`), jadi **tidak perlu API key atau akun Cloud**:

```bash
flutter pub get
flutter run
```

Untuk pratinjau cepat di web:

```bash
flutter run -d chrome
# atau buka ?tab=0..3 untuk langsung membuka tab tertentu (setelah masuk)
```

Bangun paket rilis:

```bash
flutter build web
flutter build apk
flutter build ios
```

Peta otomatis memakai gaya terang (*CARTO Positron*) atau gelap (*CARTO Dark Matter*) mengikuti tema aplikasi, menampilkan titik posisi pengguna dan garis jejak GPS secara langsung. Atribusi `© OpenStreetMap · CARTO` wajib tetap tampil; untuk aplikasi dengan banyak pengguna, pertimbangkan penyedia tile berkuota jelas atau self-host agar tidak terkena batas tile publik.

Verifikasi:

```bash
flutter analyze
flutter test
```

## Catatan

- Autentikasi bersifat **lokal di perangkat** (bukan akun server / tidak ada sinkronisasi antar perangkat selain lewat Ekspor/Impor).
- Perekaman rute memakai **GPS perangkat sungguhan** (`geolocator`) dengan penyaringan akurasi & kecepatan serta perhitungan jarak Haversine. Aplikasi meminta izin lokasi saat Merekam/Melacak; layanan lokasi harus aktif. Rute tetap dapat ditambahkan secara manual tanpa GPS.
- Peta memakai **OpenStreetMap** (`flutter_map` + tile CARTO) dan memerlukan koneksi internet untuk memuat tile; posisi & jejak GPS tetap dihitung perangkat lewat `geolocator`.
- Saran tidur & aktivitas bersifat refleksi gaya hidup, **bukan nasihat medis**.
