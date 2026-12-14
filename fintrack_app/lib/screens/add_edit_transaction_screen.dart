// File: lib/screens/add_edit_transaction_screen.dart
// Form Input Transaksi (Tambah & Edit)
// Menerapkan Asynchronous Programming untuk operasi penyimpanan ke database SQLite.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/transaction_model.dart';
import '../services/database_helper.dart';
import '../services/receipt_store.dart';

class AddEditTransactionScreen extends StatefulWidget {
  final TransactionModel?
  transaction; // Jika null = Tambah Baru, jika ada = Edit

  const AddEditTransactionScreen({super.key, this.transaction});

  @override
  State<AddEditTransactionScreen> createState() =>
      _AddEditTransactionScreenState();
}

class _AddEditTransactionScreenState extends State<AddEditTransactionScreen> {
  final _formKey = GlobalKey<FormState>(); // Key validasi form
  late TextEditingController _titleController; // Controller input judul
  late TextEditingController _amountController; // Controller input nominal
  late TextEditingController _noteController; // Controller input catatan

  late String _type; // 'income' atau 'expense'
  late String _category; // Kategori transaksi terpilih
  late DateTime _selectedDate; // Tanggal transaksi terpilih
  bool _isLoading = false; // Status loading saat operasi simpan async

  final _receipts = ReceiptStore.instance;
  XFile? _pickedReceipt;
  Future<File>? _existingReceipt;
  bool _removeReceipt = false;
  bool _isPicking = false;
  String? _receiptMessage;

  // Kategori transaksi pengeluaran
  final List<String> _expenseCategories = [
    'Makanan',
    'Transportasi',
    'Belanja',
    'Tagihan',
    'Hiburan',
    'Pendidikan',
    'Kesehatan',
    'Lain-lain',
  ];

  // Kategori transaksi pemasukan
  final List<String> _incomeCategories = [
    'Gaji',
    'Bonus & Tunjangan',
    'Investasi',
    'Penjualan',
    'Hadiah',
    'Lain-lain',
  ];

  @override
  void initState() {
    super.initState();
    // Inisialisasi nilai awal berdasarkan apakah mode Tambah atau Edit
    final tx = widget.transaction;
    _type = tx?.type ?? 'expense';
    _titleController = TextEditingController(text: tx?.title ?? '');
    _amountController = TextEditingController(
      text: tx != null ? tx.amount.toStringAsFixed(0) : '',
    );
    _noteController = TextEditingController(text: tx?.note ?? '');
    _selectedDate = tx?.date ?? DateTime.now();
    final receiptName = tx?.receiptName;
    if (receiptName != null) _existingReceipt = _receipts.resolve(receiptName);

    // Pastikan kategori awal valid
    if (tx != null) {
      _category = tx.category;
    } else {
      _category = _type == 'expense'
          ? _expenseCategories.first
          : _incomeCategories.first;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // Fungsi asinkron untuk menampilkan kalender DatePicker
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (mounted && picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _pickReceipt() async {
    if (_isPicking || _isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isPicking = true;
      _receiptMessage = null;
    });
    try {
      // Android memakai pemilih sistem: hanya foto yang pengguna pilih.
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
      );
      if (!mounted) return;
      if (selected == null) {
        setState(() => _receiptMessage = 'Pemilihan foto dibatalkan.');
        return;
      }
      await _receipts.validate(selected);
      if (!mounted) return;
      setState(() {
        _pickedReceipt = selected;
        _removeReceipt = false;
      });
    } on PlatformException catch (e) {
      final message = e.code.contains('access') || e.code.contains('permission')
          ? 'Akses foto ditolak atau dibatasi. Periksa izin FinTrack di Pengaturan.'
          : 'Galeri tidak dapat dibuka. Coba lagi atau simpan tanpa foto.';
      if (mounted) setState(() => _receiptMessage = message);
    } on FormatException catch (e) {
      if (mounted) setState(() => _receiptMessage = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _receiptMessage =
              'Foto tidak dapat diakses. Coba lagi atau simpan tanpa foto.',
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  Widget _preview(File file) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: Image.file(
      file,
      height: 170,
      width: double.infinity,
      fit: BoxFit.contain,
      semanticLabel: 'Pratinjau foto struk',
      errorBuilder: (_, _, _) =>
          const Text('Foto tidak tersedia. Pilih foto pengganti.'),
    ),
  );

  Widget _receiptField() {
    final picked = _pickedReceipt;
    final existing = _existingReceipt;
    final hasReceipt = picked != null || (existing != null && !_removeReceipt);
    final supportsGallery = Platform.isAndroid || Platform.isIOS;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bukti transaksi (opsional)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (picked != null)
          _preview(File(picked.path))
        else if (existing != null && !_removeReceipt)
          FutureBuilder<File>(
            future: existing,
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Text('Foto tidak tersedia.');
              final file = snapshot.data;
              return file == null
                  ? const LinearProgressIndicator()
                  : _preview(file);
            },
          )
        else
          const Text('Lampirkan foto struk agar mudah dilihat kembali.'),
        if (_isPicking) const LinearProgressIndicator(),
        if (_receiptMessage != null)
          Semantics(liveRegion: true, child: Text(_receiptMessage!)),
        if (!supportsGallery)
          const Text('Pemilihan foto tersedia pada Android dan iOS.'),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _isPicking || !supportsGallery ? null : _pickReceipt,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(hasReceipt ? 'Ganti foto' : 'Pilih dari galeri'),
            ),
            if (hasReceipt)
              TextButton.icon(
                onPressed: _isPicking
                    ? null
                    : () => setState(() {
                        _pickedReceipt = null;
                        _removeReceipt = true;
                        _receiptMessage = null;
                      }),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Lepas foto'),
              ),
          ],
        ),
      ],
    );
  }

  // Fungsi asinkron untuk memvalidasi dan menyimpan transaksi ke SQLite
  Future<void> _saveTransaction() async {
    // Validasi form input
    if (_isLoading || _isPicking || !_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true; // Tampilkan status loading indikator
    });

    final double amount =
        double.tryParse(_amountController.text.replaceAll(',', '')) ?? 0.0;

    String? newReceipt;
    var committed = false;
    try {
      // Salin foto hanya saat Simpan. Batal edit tidak menyentuh struk lama.
      final picked = _pickedReceipt;
      if (picked != null) newReceipt = await _receipts.persist(picked);
      final item = TransactionModel(
        id: widget.transaction?.id,
        title: _titleController.text.trim(),
        amount: amount,
        type: _type,
        category: _category,
        date: _selectedDate,
        note: _noteController.text.trim(),
        receiptName:
            newReceipt ??
            (_removeReceipt ? null : widget.transaction?.receiptName),
      );
      if (widget.transaction == null) {
        await DatabaseHelper.instance.insertTransaction(item);
      } else {
        final updated = await DatabaseHelper.instance.updateTransaction(item);
        if (updated != 1) throw StateError('Transaksi tidak ditemukan');
      }
      committed = true;

      if (!mounted) return;

      // Beri feedback notifikasi SnackBar ke pengguna
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.transaction == null
                ? 'Transaksi berhasil dicatat ke SQLite!'
                : 'Perubahan transaksi berhasil diperbarui!',
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Tutup halaman form dan kembalikan sinyal true untuk me-refresh data
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!committed) await _receipts.remove(newReceipt);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Gagal menyimpan transaksi. Coba lagi.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.transaction != null;
    final categories = _type == 'expense'
        ? _expenseCategories
        : _incomeCategories;

    // Pastikan kategori saat berganti tipe tetap cocok dengan list
    if (!categories.contains(_category)) {
      _category = categories.first;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Transaksi' : 'Tambah Transaksi'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SegmentedButton: Pilihan Tipe Transaksi
                    Center(
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'expense',
                            label: Text('Pengeluaran'),
                            icon: Icon(
                              Icons.arrow_upward,
                              color: Colors.redAccent,
                            ),
                          ),
                          ButtonSegment(
                            value: 'income',
                            label: Text('Pemasukan'),
                            icon: Icon(
                              Icons.arrow_downward,
                              color: Colors.green,
                            ),
                          ),
                        ],
                        selected: {_type},
                        onSelectionChanged: (Set<String> newSelection) {
                          setState(() {
                            _type = newSelection.first;
                            _category = _type == 'expense'
                                ? _expenseCategories.first
                                : _incomeCategories.first;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Input Judul Transaksi
                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Judul Transaksi',
                        hintText: 'Misal: Beli Nasi Goreng, Gaji Bulanan',
                        prefixIcon: const Icon(Icons.title),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Judul transaksi wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Input Nominal Transaksi
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Nominal (Rupiah)',
                        hintText: 'Contoh: 50000',
                        prefixIcon: const Icon(Icons.attach_money),
                        prefixText: 'Rp ',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nominal wajib diisi';
                        }
                        final numValue = double.tryParse(
                          value.replaceAll(',', ''),
                        );
                        if (numValue == null ||
                            !numValue.isFinite ||
                            numValue <= 0) {
                          return 'Masukkan angka nominal yang valid dan lebih dari 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Dropdown Kategori
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      decoration: InputDecoration(
                        labelText: 'Kategori',
                        prefixIcon: const Icon(Icons.category_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      items: categories.map((cat) {
                        return DropdownMenuItem(value: cat, child: Text(cat));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _category = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),

                    // Pemilihan Tanggal Transaksi
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _pickDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade400),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              color: Colors.blueAccent,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tanggal Transaksi',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DateFormat(
                                      'EEEE, dd MMMM yyyy',
                                      'id_ID',
                                    ).format(_selectedDate),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Input Catatan Tambahan (Opsional)
                    TextFormField(
                      controller: _noteController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Catatan Tambahan (Opsional)',
                        hintText: 'Tambahkan keterangan detail atau lokasi pengeluaran...',
                        prefixIcon: const Icon(Icons.notes),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _receiptField(),
                    const SizedBox(height: 24),

                    // Tombol Simpan Transaksi (Async Action)
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _isPicking ? null : _saveTransaction,
                        icon: const Icon(Icons.save),
                        label: Text(
                          isEditing
                              ? 'Perbarui Transaksi'
                              : 'Simpan Transaksi ke Database',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
