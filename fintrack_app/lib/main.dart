// File: lib/main.dart
// Entry point utama aplikasi FinTrack - Catatan Keuangan Multiplatform
// Mengatur inisialisasi awal, tema persisten (SharedPreferences), dan konfigurasi aplikasi.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'screens/ledger_screen.dart';
import 'services/preference_service.dart';
import 'theme/fintrack_theme.dart';
import 'widgets/fintrack_brand_mark.dart';

void main() async {
  // Memastikan binding Flutter engine telah terinisialisasi sebelum operasi asinkron
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi basis data SQLite FFI jika berjalan di platform Desktop (Windows / Linux)
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  await initializeDateFormatting('id_ID');

  // Membaca preferensi mode tema pengguna dari SharedPreferences secara asinkron
  final bool initialDarkMode = await PreferenceService.isDarkMode();

  // Jalankan aplikasi dengan state tema awal
  runApp(FinTrackApp(initialDarkMode: initialDarkMode));
}

class FinTrackApp extends StatefulWidget {
  final bool initialDarkMode;

  const FinTrackApp({super.key, required this.initialDarkMode});

  @override
  State<FinTrackApp> createState() => _FinTrackAppState();
}

class _FinTrackAppState extends State<FinTrackApp> {
  late bool _isDarkMode;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.initialDarkMode;
  }

  // Callback untuk mengubah tema aplikasi secara dinamis
  void _toggleTheme(bool isDark) {
    setState(() {
      _isDarkMode = isDark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FinTrack - Catatan Keuangan',
      debugShowCheckedModeBanner: false,

      theme: FinTrackTheme.light,
      darkTheme: FinTrackTheme.dark,

      // Mengikuti state _isDarkMode yang disimpan di SharedPreferences
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,

      // Halaman beranda utama
      home: LedgerScreen(
        onThemeChanged: _toggleTheme,
        brand: const FinTrackBrandMark(size: 36),
      ),
    );
  }
}
