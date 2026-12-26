# DuitlySpace💸

Aplikasi pencatat keuangan pribadi untuk Android dengan widget layar utama yang bisa dikustomisasi. Semua data tersimpan lokal di perangkat, tanpa akun dan tanpa internet.

## Fitur

- **Aset:** kelola dompet digital dan uang tunai. Saldo dihitung dari saldo awal ditambah seluruh transaksi.
- **Transaksi:** catat pemasukan dan pengeluaran lengkap dengan kategori, tanggal, dan catatan. Transaksi bisa diedit atau dihapus (geser ke kiri di Riwayat).
- **Riwayat:** daftar transaksi per bulan, dikelompokkan per hari, dengan filter pemasukan dan pengeluaran.
- **Statistik:** pie chart pengeluaran per kategori untuk setiap bulan (dihitung dari tanggal 1), plus perbandingan dengan bulan sebelumnya.
- **Report bulanan:** ringkasan pemasukan, pengeluaran, selisih, dan rincian per kategori.
- **Widget layar utama:** menampilkan total pengeluaran langsung dari database.
  - Periode: hari ini, minggu ini, atau bulan ini.
  - Filter kategori dan wallet.
  - Bentuk: square, circle, atau cloud.
  - Gambar latar dari galeri.
  - Mode Sadar Diri: gambar dan label berganti saat pengeluaran melewati batas yang kamu tentukan.
  - Tombol "+ Tambah" langsung membuka form transaksi.

## Teknologi

| Bagian | Yang dipakai |
| --- | --- |
| Framework | Flutter (Dart), Material 3 |
| Database | SQLite (`sqflite`) |
| State management | `provider` |
| Grafik | `fl_chart` |
| Widget layar utama | `home_widget` + `AppWidgetProvider` native (Kotlin) |
| Gambar latar widget | `image_picker`, `path_provider` |
| Font | `google_fonts` (Bangers dan Fredoka) |

Platform yang didukung: Android. Dibutuhkan Flutter 3.22 atau lebih baru.

## Struktur proyek

```
lib/
  main.dart             # entry point, navigasi, penanganan deep link widget
  theme.dart            # tema komik dan komponen UI (ComicCard, Sticker, dll.)
  data.dart             # model dan akses database SQLite
  app_state.dart        # state aplikasi dan konfigurasi widget
  pages.dart            # Beranda, Riwayat, Statistik, Report, Aset, form transaksi
  widget_settings.dart  # halaman Pengaturan Widget
android/app/src/main/
  kotlin/.../ExpenseWidgetProvider.kt   # render widget dan hitung total dari SQLite
  res/layout, res/xml, res/drawable     # tampilan dan konfigurasi widget
```

## Cara menjalankan

```bash
git clone https://github.com/<username>/duitlyspace.git
cd duitlyspace
flutter pub get
flutter run
```

Pasang widget dengan menahan lama layar utama, pilih Widget, lalu pilih DuitlySpace. Pengaturan widget ada di Beranda, ikon widget di kanan atas.

## Build APK

```bash
flutter build apk --release
```

Hasilnya ada di `build/app/outputs/flutter-apk/app-release.apk`. Pastikan izin `INTERNET` sudah ada di `AndroidManifest.xml` supaya font bisa diunduh.

## Catatan

- Data hanya tersimpan di perangkat dan tidak disinkronkan ke cloud.
- Widget diperbarui setiap ada perubahan transaksi, dan secara berkala oleh sistem Android sekitar tiap 30 menit.