import 'dart:io';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ReceiptStore {
  ReceiptStore({Future<Directory> Function()? documents})
    : _documents = documents ?? getApplicationDocumentsDirectory;

  static final instance = ReceiptStore();
  static const maxBytes = 12 * 1024 * 1024;
  final Future<Directory> Function() _documents;
  static final _validName = RegExp(r'^receipt_[A-Za-z0-9_-]+$');

  Future<Directory> _root() async =>
      Directory(p.join((await _documents()).path, 'receipts'));

  Future<File> resolve(String name) async {
    // DB hanya menyimpan nama relatif milik aplikasi, bukan path galeri.
    if (!_validName.hasMatch(name)) {
      throw const FormatException('Nama struk tidak valid');
    }
    return File(p.join((await _root()).path, name, 'photo'));
  }

  Future<void> validate(XFile source) async {
    final length = await source.length();
    if (length == 0 || length > maxBytes) {
      throw const FormatException(
        'Foto harus berukuran antara 1 byte dan 12 MB.',
      );
    }
    try {
      // Verifikasi gambar sungguhan; ekstensi berkas saja tidak cukup.
      final codec = await ui.instantiateImageCodec(
        await source.readAsBytes(),
        targetWidth: 128,
      );
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
    } catch (_) {
      throw const FormatException(
        'Format foto tidak dapat dibaca. Pilih foto lain.',
      );
    }
  }

  Future<String> persist(XFile source) async {
    final root = await (await _root()).create(recursive: true);
    final folder = await root.createTemp('receipt_');
    try {
      await source.saveTo(p.join(folder.path, 'photo'));
      return p.basename(folder.path);
    } catch (_) {
      await remove(p.basename(folder.path));
      rethrow;
    }
  }

  Future<void> remove(String? name) async {
    if (name == null || !_validName.hasMatch(name)) return;
    try {
      final folder = (await resolve(name)).parent;
      if (await folder.exists()) await folder.delete(recursive: true);
    } on IOException {
      // Pembersihan best effort: jangan laporkan DB gagal setelah commit.
    }
  }
}
