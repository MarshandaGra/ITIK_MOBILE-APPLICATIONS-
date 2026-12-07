import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/kelas_guru.dart';
import '../../models/materi.dart';
import '../../models/mapel_option.dart';
import '../../theme/app_theme.dart';
import '../../widgets/shared_widgets.dart';

/// Form tambah/edit materi. Jika [materiId] diisi -> mode edit.
class MateriFormScreen extends StatefulWidget {
  final String? materiId;
  final String? initialMapelId;
  const MateriFormScreen({super.key, this.materiId, this.initialMapelId});

  @override
  State<MateriFormScreen> createState() => _MateriFormScreenState();
}

class _MateriFormScreenState extends State<MateriFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController babCtrl;
  late final TextEditingController judulCtrl;
  late final TextEditingController deskripsiCtrl;
  late final TextEditingController youtubeCtrl;
  List<MapelOption> _mapelOptions = [];
  List<KelasGuru> _kelasOptions = [];
  String? _idMapel;
  List<String> _selectedKelasIds = [];
  String? _mapelError;
  String? _kelasError;
  bool _loadingMapel = true;
  bool _loadingKelas = true;
  PlatformFile? _selectedPdf;
  Uint8List? _selectedPdfBytes;
  bool _saving = false;

  bool get isEdit => widget.materiId != null;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppProvider>();
    final existing = isEdit ? app.materiById(widget.materiId!) : null;
    babCtrl = TextEditingController(text: existing?.bab ?? '');
    judulCtrl = TextEditingController(text: existing?.judul ?? '');
    _selectedKelasIds = List<String>.from(existing?.kelasIds ?? const []);
    deskripsiCtrl = TextEditingController(text: existing?.deskripsi ?? '');
    youtubeCtrl = TextEditingController(text: existing?.linkYoutube ?? '');
    _idMapel = existing?.idMapel ?? widget.initialMapelId;
    _loadMapelOptions(_idMapel);
    _loadKelasOptions();
  }

  Future<void> _loadMapelOptions(String? currentId) async {
    setState(() {
      _loadingMapel = true;
      _mapelError = null;
    });
    try {
      final options = await context
          .read<AppProvider>()
          .loadMapelOptions(currentId: currentId);
      if (!mounted) return;
      setState(() {
        _mapelOptions = options;
        if (!options.any((mapel) => mapel.id == _idMapel)) {
          _idMapel = null;
        }
        _loadingMapel = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _mapelError = 'Gagal memuat mata pelajaran: $error';
        _loadingMapel = false;
      });
    }
  }

  Future<void> _loadKelasOptions() async {
    setState(() {
      _loadingKelas = true;
      _kelasError = null;
    });
    try {
      final options = await context.read<AppProvider>().loadGuruKelas();
      if (!mounted) return;
      setState(() {
        _kelasOptions = options;
        final availableIds = options.map((kelas) => kelas.id).toSet();
        _selectedKelasIds.removeWhere((id) => !availableIds.contains(id));
        _loadingKelas = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _kelasError = 'Gagal memuat kelas: $error';
        _loadingKelas = false;
      });
    }
  }

  @override
  void dispose() {
    babCtrl.dispose();
    judulCtrl.dispose();
    deskripsiCtrl.dispose();
    youtubeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pilihPdf() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (!mounted || file == null) return;
      if (file.extension?.toLowerCase() != 'pdf') {
        showAppToast(context, 'File materi harus berformat PDF.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 10 * 1024 * 1024) {
        showAppToast(context, 'Ukuran file PDF maksimal 10 MB.');
        return;
      }

      setState(() {
        _selectedPdf = file;
        _selectedPdfBytes = bytes;
      });
    } catch (error) {
      if (mounted) showAppToast(context, 'Gagal memilih PDF: $error');
    }
  }

  Future<void> _simpan() async {
    if (_saving) return;
    if (_loadingMapel ||
        _mapelError != null ||
        _loadingKelas ||
        _kelasError != null) {
      showAppToast(context, 'Mata pelajaran atau kelas belum berhasil dimuat.');
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final app = context.read<AppProvider>();
    final existing = isEdit ? app.materiById(widget.materiId!) : null;
    if (isEdit && existing == null) {
      showAppToast(
          context, 'Materi tidak ditemukan. Muat ulang daftar materi.');
      return;
    }
    setState(() => _saving = true);
    try {
      final materi = Materi(
        id: existing?.id ?? '',
        bab: babCtrl.text.trim(),
        judul: judulCtrl.text.trim(),
        kelas: _kelasOptions
            .where((kelas) => _selectedKelasIds.contains(kelas.id))
            .map((kelas) => kelas.namaTampilan)
            .join(', '),
        kelasIds: List<String>.from(_selectedKelasIds),
        deskripsi: deskripsiCtrl.text.trim(),
        isi: existing?.isi ?? '',
        idMapel: _idMapel,
        linkYoutube:
            youtubeCtrl.text.trim().isEmpty ? null : youtubeCtrl.text.trim(),
        pdfName: existing?.pdfName ?? '',
        ukuran: existing?.ukuran ?? '',
        oleh: existing?.oleh ?? '',
        tanggal: existing?.tanggal ?? '',
      );
      if (isEdit) {
        await app.editMateri(
          widget.materiId!,
          materi,
          pdfBytes: _selectedPdfBytes,
          pdfName: _selectedPdf?.name,
        );
      } else {
        await app.tambahMateri(
          materi,
          pdfBytes: _selectedPdfBytes,
          pdfName: _selectedPdf?.name,
        );
      }
      if (!mounted) return;
      showAppToast(
        context,
        isEdit ? 'Materi berhasil diperbarui ✔' : 'Materi berhasil disimpan ✔',
      );
      Navigator.pop(context);
    } catch (error) {
      if (mounted) showAppToast(context, 'Gagal menyimpan materi: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final materi = isEdit
        ? context.watch<AppProvider>().materiById(widget.materiId!)
        : null;

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(2, 8, 2, 14),
                child: Text(
                  'Lengkapi formulir di bawah ini untuk menambahkan materi pembelajaran baru.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                ),
              ),
              AppCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEdit
                            ? 'Formulir Edit Materi'
                            : 'Formulir Materi Baru',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Tanda bintang (*) menandakan kolom wajib diisi.',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                      const SizedBox(height: 16),
                      _label('Judul Materi *'),
                      TextFormField(
                        controller: judulCtrl,
                        maxLength: 150,
                        decoration: const InputDecoration(
                          hintText: 'Masukkan judul materi',
                        ),
                        validator: (value) {
                          final judul = (value ?? '').trim();
                          if (judul.isEmpty) return 'Judul materi wajib diisi.';
                          if (judul.length > 150) {
                            return 'Judul materi maksimal 150 karakter.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _label('Mata Pelajaran *'),
                      if (_loadingMapel)
                        const LinearProgressIndicator()
                      else if (_mapelError != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _mapelError!,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.red),
                            ),
                            TextButton(
                              onPressed: () => _loadMapelOptions(_idMapel),
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        )
                      else
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue:
                              _mapelOptions.any((mapel) => mapel.id == _idMapel)
                                  ? _idMapel
                                  : null,
                          items: _mapelOptions
                              .map((mapel) => DropdownMenuItem(
                                    value: mapel.id,
                                    child: Text(
                                      mapel.nama,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: _mapelOptions.isEmpty
                              ? null
                              : (value) => setState(() => _idMapel = value),
                          decoration: InputDecoration(
                            hintText: _mapelOptions.isEmpty
                                ? 'Mata pelajaran belum tersedia'
                                : 'Pilih mata pelajaran',
                          ),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Mata pelajaran wajib dipilih.'
                              : null,
                        ),
                      const SizedBox(height: 14),
                      _label('Bab'),
                      TextFormField(
                        controller: babCtrl,
                        maxLength: 50,
                        decoration:
                            const InputDecoration(hintText: 'Contoh: Bab 1'),
                        validator: (value) {
                          if ((value ?? '').trim().length > 50) {
                            return 'Bab maksimal 50 karakter.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _label('Kelas *'),
                      if (_loadingKelas)
                        const LinearProgressIndicator()
                      else if (_kelasError != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _kelasError!,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.red),
                            ),
                            TextButton(
                              onPressed: _loadKelasOptions,
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        )
                      else
                        DropdownButtonFormField<String>(
                          key: ValueKey(_selectedKelasIds.length),
                          isExpanded: true,
                          items: _kelasOptions
                              .where((kelas) =>
                                  !_selectedKelasIds.contains(kelas.id))
                              .map((kelas) => DropdownMenuItem(
                                    value: kelas.id,
                                    child: Text(
                                      kelas.namaTampilan,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: _kelasOptions
                                  .every((kelas) =>
                                      _selectedKelasIds.contains(kelas.id))
                              ? null
                              : (value) {
                                  if (value == null) return;
                                  setState(() {
                                    if (!_selectedKelasIds.contains(value)) {
                                      _selectedKelasIds.add(value);
                                    }
                                  });
                                },
                          decoration: InputDecoration(
                            hintText: _kelasOptions.isEmpty
                                ? 'Kelas belum tersedia'
                                : _selectedKelasIds.length ==
                                        _kelasOptions.length
                                    ? 'Semua kelas sudah dipilih'
                                    : 'Pilih kelas',
                          ),
                          validator: (_) => _selectedKelasIds.isEmpty
                              ? 'Kelas wajib dipilih.'
                              : null,
                        ),
                      if (_selectedKelasIds.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: _kelasOptions
                              .where((kelas) =>
                                  _selectedKelasIds.contains(kelas.id))
                              .map((kelas) => InputChip(
                                    label: Text(kelas.namaTampilan),
                                    onDeleted: () => setState(() {
                                      _selectedKelasIds.remove(kelas.id);
                                    }),
                                  ))
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 14),
                      _label('Deskripsi'),
                      TextFormField(
                        controller: deskripsiCtrl,
                        minLines: 3,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          hintText:
                              'Masukkan ringkasan atau deskripsi materi...',
                        ),
                      ),
                      const SizedBox(height: 14),
                      _label('File PDF Materi'),
                      OutlinedButton.icon(
                        onPressed: _saving ? null : _pilihPdf,
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: Text(_selectedPdf == null
                            ? 'Pilih file PDF'
                            : _selectedPdf!.name),
                      ),
                      const Text(
                        'Unggah file PDF materi (maksimal 10 MB). Siswa dapat langsung membaca PDF ini di portal pembelajaran.',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                      if (_selectedPdf == null &&
                          (materi?.pdfName.isNotEmpty ?? false))
                        Text(
                          'PDF saat ini: ${materi!.pdfName}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.muted),
                        ),
                      if (_selectedPdf == null && materi?.pdfUrl != null)
                        SelectableText(
                          materi!.pdfUrl!,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.muted),
                        ),
                      if (_selectedPdf != null)
                        TextButton(
                          onPressed: _saving
                              ? null
                              : () => setState(() {
                                    _selectedPdf = null;
                                    _selectedPdfBytes = null;
                                  }),
                          child: const Text('Hapus pilihan'),
                        ),
                      const SizedBox(height: 14),
                      _label('Link YouTube Video Pembelajaran'),
                      TextFormField(
                        controller: youtubeCtrl,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          hintText: 'https://www.youtube.com/watch?v=...',
                        ),
                        validator: (value) {
                          final link = (value ?? '').trim();
                          if (link.isEmpty) return null;
                          if (link.length > 255) {
                            return 'Link YouTube maksimal 255 karakter.';
                          }
                          final uri = Uri.tryParse(link);
                          if (uri == null ||
                              !uri.hasScheme ||
                              !['http', 'https'].contains(uri.scheme) ||
                              uri.host.isEmpty) {
                            return 'Masukkan URL YouTube yang valid.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Opsional: tautkan video YouTube untuk membantu penjelasan materi.',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ]),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style:
                    ElevatedButton.styleFrom(backgroundColor: AppColors.purple),
                onPressed: _saving ? null : _simpan,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isEdit ? 'Simpan Perubahan' : 'Simpan Materi'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(s,
            style:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
      );
}
