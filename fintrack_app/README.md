# FinTrack — UAS Pemrograman Multiplatform (Kelas A)

FinTrack adalah aplikasi Flutter dan Dart untuk mencatat pemasukan dan pengeluaran pribadi tanpa koneksi internet. Dikembangkan dari proyek UTS oleh Noval Dwi Pamungkas.

## Fitur

- **UTS:** tambah, lihat, ubah, dan hapus transaksi; pencarian dan filter tipe; ringkasan saldo; statistik kategori; tips keuangan lokal; tema, nama pengguna, dan batas anggaran yang tersimpan.
- **UAS:** lampirkan foto struk dari galeri pada transaksi. Dari form tambah/edit, pilih foto, lihat pratinjau, lalu simpan. Ketuk transaksi bertanda **Ada bukti transaksi** untuk melihat, mengganti, atau melepas foto. Foto opsional; membatalkan pemilih tidak menghapus lampiran sebelumnya.

## Menjalankan

Gunakan Flutter 3.47.2/Dart 3.13.2 (versi yang digunakan pada pengembangan) dan perangkat Android atau Android Studio Emulator.

```bash
flutter pub get
flutter devices
flutter run -d <ID_ANDROID>
```

`<ID_ANDROID>` adalah ID dari `flutter devices`. Untuk iOS, gunakan macOS dengan Xcode; pemilihan foto memerlukan konfigurasi `NSPhotoLibraryUsageDescription` yang sudah ada di `ios/Runner/Info.plist`. Dukungan iOS belum diuji. Pemilihan struk hanya diaktifkan pada Android/iOS, dan Web bukan target aplikasi ini.

## Implementasi

| Komponen | Peran |
|---|---|
| `lib/screens/add_edit_transaction_screen.dart`, `image_picker` | Membuka galeri secara asinkron, menampilkan indikator dan pratinjau, menangani pembatalan, penolakan akses bila dilaporkan OS, atau foto gagal dibaca. |
| `lib/services/receipt_store.dart`, `path_provider`, `path` | Memeriksa foto maksimal 12 MiB, lalu menyimpan salinan privat dalam folder aplikasi saat transaksi disimpan. Foto asli galeri tidak diubah. |
| `lib/services/database_helper.dart`, `sqflite` | Migrasi SQLite v1 ke v2 menambah kolom opsional `receipt_name` tanpa menghapus baris UTS. Kolom menyimpan nama relatif; foto lama dibersihkan setelah perubahan DB berhasil. |
| `lib/services/preference_service.dart`, `shared_preferences` | Tetap menyimpan tema, nama, dan batas anggaran secara lokal. |
| `intl` dan `sqflite_common_ffi` | Format tanggal/Rupiah Indonesia; backend SQLite untuk tes host serta desktop Windows/Linux. |

Android menggunakan pemilih konten sistem, tanpa meminta izin baca seluruh galeri. Android modern memberi akses terbatas pada gambar yang dipilih. iOS memakai pemilih foto sistem dan menyediakan deskripsi akses foto untuk mekanisme platform yang memerlukannya. Tidak ada kamera, unggahan foto, atau layanan cloud.

## Pengujian

```bash
flutter analyze
flutter test
flutter build apk --debug
```

Tes SQLite memakai database sementara terpisah dari data pengguna. Tes mencakup CRUD, agregasi, migrasi v1, buka ulang database, salinan foto setelah sumber dihapus, penggantian/pelepasan foto, dan penolakan input rusak. Tes SharedPreferences di host menggunakan mock; itu bukan bukti persistensi setelah aplikasi Android ditutup.

Untuk uji perangkat, pilih foto uji dari galeri, simpan transaksi, pindah offline, tutup paksa lalu buka ulang tanpa menghapus data. Periksa transaksi, pratinjau struk, tema, nama, dan anggaran. Ulangi untuk alur batal, ganti, lepas, dan hapus. Screenshot di direktori `screenshots/` yang bernama `01_dashboard_light.png` sampai `05_pengaturan_preferensi.png` adalah bukti historis UTS, bukan hasil uji UAS.
