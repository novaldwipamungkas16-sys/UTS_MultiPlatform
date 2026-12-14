# FinTrack — UAS Pemrograman Multiplatform

FinTrack mencatat pemasukan, pengeluaran, saldo, anggaran, dan statistik kategori. Versi UAS menambahkan foto struk dari galeri Android/iOS. Transaksi tersimpan di SQLite, foto disalin ke penyimpanan privat aplikasi, dan preferensi disimpan lewat SharedPreferences. Transaksi dan foto dapat dibuka kembali tanpa internet.

## Jalankan di Android

```sh
cd fintrack_app
flutter pub get
flutter devices
flutter run -d <ID_ANDROID>
```

Buka form tambah transaksi, pilih foto dari galeri, lalu simpan. Buka kembali transaksi untuk melihat, mengganti, atau melepas lampiran.

## Pengujian

```sh
cd fintrack_app
flutter analyze
flutter test
```

Pengujian perangkat pada emulator Android Pixel_5 mencakup pemilihan foto, penyimpanan transaksi, serta pembukaan kembali foto dan tema gelap setelah aplikasi ditutup paksa tanpa koneksi. iOS belum diuji. Lihat [bukti Android](fintrack_app/screenshots/uas/) dan [dokumentasi proyek](fintrack_app/README.md).

Dokumen dan skrip UTS dipertahankan sebagai arsip. Laporan UAS dikumpulkan terpisah melalui Google Drive.
