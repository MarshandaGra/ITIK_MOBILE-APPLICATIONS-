import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/hasil_kuis.dart';
import '../../models/kuis.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/shared_widgets.dart';

class GuruNilaiDetailScreen extends StatefulWidget {
  const GuruNilaiDetailScreen({
    super.key,
    required this.hasil,
  });

  final HasilKuis hasil;

  @override
  State<GuruNilaiDetailScreen> createState() => _GuruNilaiDetailScreenState();
}

class _GuruNilaiDetailScreenState extends State<GuruNilaiDetailScreen> {
  late Future<GuruNilaiDetail> _detailFuture;
  final Map<String, TextEditingController> _nilaiControllers = {};
  final Map<String, TextEditingController> _catatanControllers = {};
  String? _savingSoalId;

  @override
  void initState() {
    super.initState();
    _detailFuture =
        context.read<AppProvider>().loadGuruNilaiDetail(widget.hasil.id);
  }

  @override
  void dispose() {
    for (final controller in _nilaiControllers.values) {
      controller.dispose();
    }
    for (final controller in _catatanControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(
    Map<String, TextEditingController> controllers,
    String id,
    String initialValue,
  ) {
    return controllers.putIfAbsent(
      id,
      () => TextEditingController(text: initialValue),
    );
  }

  Future<void> _muatUlang() async {
    final future =
        context.read<AppProvider>().loadGuruNilaiDetail(widget.hasil.id);
    setState(() {
      _detailFuture = future;
    });
    await future;
  }

  Future<void> _simpanPenilaian(EvaluasiSoal soal) async {
    final idSoal = soal.idSoal;
    if (idSoal == null || idSoal.isEmpty) {
      showAppToast(context, 'ID soal tidak ditemukan. Muat ulang detail nilai.');
      return;
    }

    final nilaiText = _nilaiController(idSoal, soal).text.trim();
    final nilai = double.tryParse(nilaiText);
    if (nilai == null ||
        !RegExp(r'^\d*\.?\d{0,2}$').hasMatch(nilaiText) ||
        nilai < 0 ||
        nilai > soal.bobot) {
      showAppToast(context, 'Nilai harus 0–${formatSkor(soal.bobot)} (maks. 2 desimal).');
      return;
    }

    setState(() => _savingSoalId = idSoal);
    try {
      await context.read<AppProvider>().nilaiEssayGuru(
            hasilId: widget.hasil.id,
            soalId: idSoal,
            nilai: nilai,
            catatanGuru: _catatanController(idSoal, soal).text.trim(),
          );
      if (!mounted) return;
      showAppToast(context, 'Penilaian esai berhasil disimpan.');
      final future =
          context.read<AppProvider>().loadGuruNilaiDetail(widget.hasil.id);
      setState(() {
        _detailFuture = future;
      });
    } catch (error) {
      if (mounted) showAppToast(context, 'Gagal menyimpan penilaian: $error');
    } finally {
      if (mounted) setState(() => _savingSoalId = null);
    }
  }

  TextEditingController _nilaiController(String idSoal, EvaluasiSoal soal) =>
      _controller(
        _nilaiControllers,
        idSoal,
        soal.nilaiEsai == null ? '' : formatSkor(soal.nilaiEsai!),
      );

  TextEditingController _catatanController(String idSoal, EvaluasiSoal soal) =>
      _controller(
        _catatanControllers,
        idSoal,
        soal.catatanGuru ?? '',
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: simpleAppBar('Detail Nilai Siswa'),
      body: SafeArea(
        child: FutureBuilder<GuruNilaiDetail>(
          future: _detailFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Detail nilai gagal dimuat.'),
                      const SizedBox(height: 8),
                      Text(
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _muatUlang,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final detail = snapshot.data;
            if (detail == null) {
              return const Center(child: Text('Detail nilai tidak tersedia.'));
            }
            return _konten(detail);
          },
        ),
      ),
    );
  }

  Widget _konten(GuruNilaiDetail detail) {
    final soalPilihanGanda =
        detail.soal.where((soal) => soal.jenis != Soal.esai).toList();
    final jumlahBenar = soalPilihanGanda
        .where((soal) =>
            soal.jawabanBenar != null &&
            soal.jawabanDipilih == soal.jawabanBenar)
        .length;
    final jumlahSalah = soalPilihanGanda.length - jumlahBenar;
    final essayQuestions =
        detail.soal.where((soal) => soal.jenis == Soal.esai).toList();
    final jumlahEssayDinilai =
        essayQuestions.where((soal) => soal.nilaiEsai != null).length;
    final menungguPenilaian = detail.statusValidasi == 'menunggu penilaian';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Data Siswa',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(widget.hasil.siswa),
              const SizedBox(height: 4),
              Text(
                '${widget.hasil.kuis} • Percobaan ke-${widget.hasil.percobaanKe}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const Divider(height: 24),
              Text(
                detail.nilai == null
                    ? essayQuestions.isNotEmpty
                        ? 'Nilai akhir menunggu semua soal esai dinilai.'
                        : 'Nilai akhir belum tersedia.'
                    : 'Nilai akhir: ${formatSkor(detail.nilai!)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (essayQuestions.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '$jumlahEssayDinilai dari ${essayQuestions.length} soal esai sudah dinilai.',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
              if (menungguPenilaian && !detail.bolehMenilaiEssay) ...[
                const SizedBox(height: 8),
                const Text(
                  'Penilaian hanya dapat dilakukan oleh pembuat kuis.',
                  style: TextStyle(color: AppColors.orange, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            if (soalPilihanGanda.isNotEmpty) ...[
              Expanded(
                child: _statCard(
                  essayQuestions.isEmpty ? 'Jawaban Benar' : 'PG Benar',
                  '$jumlahBenar',
                  AppColors.green,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statCard(
                  essayQuestions.isEmpty ? 'Jawaban Salah' : 'PG Salah',
                  '$jumlahSalah',
                  AppColors.red,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: _statCard(
                'Total Soal',
                '${detail.soal.length}',
                AppColors.blue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Evaluasi Jawaban per Soal',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (detail.soal.isEmpty)
          const AppCard(child: Text('Tidak ada detail soal untuk ditampilkan.'))
        else
          ...detail.soal.indexed.map(
            (entry) => _soalCard(entry.$1 + 1, entry.$2, detail),
          ),
      ],
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _soalCard(int nomor, EvaluasiSoal soal, GuruNilaiDetail detail) {
    final essay = soal.jenis == Soal.esai;
    final benar = !essay &&
        soal.jawabanBenar != null &&
        soal.jawabanDipilih == soal.jawabanBenar;
    final idSoal = soal.idSoal ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    'Soal #$nomor (Bobot: ${formatSkor(soal.bobot)}%)',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                AppPill(
                  label: essay
                      ? soal.nilaiEsai == null
                          ? 'Belum dinilai'
                          : 'Sudah dinilai'
                      : benar
                          ? 'Benar'
                          : soal.jawabanDipilih == null
                              ? 'Tidak dijawab'
                              : 'Salah',
                  color: essay
                      ? AppColors.blue
                      : benar
                          ? AppColors.green
                          : AppColors.orange,
                  background: essay
                      ? AppColors.blueLight
                      : benar
                          ? AppColors.greenLight
                          : AppColors.orangeLight,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(soal.pertanyaan),
            if (soal.gambarUrl != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  soal.gambarUrl!,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Text(
                    'Gambar soal gagal dimuat.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (essay)
              _jawabanEssay(soal, detail, idSoal)
            else
              ..._opsiPilihanGanda(soal),
          ],
        ),
      ),
    );
  }

  Widget _jawabanEssay(
    EvaluasiSoal soal,
    GuruNilaiDetail detail,
    String idSoal,
  ) {
    final jawaban = soal.jawabanTeks.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Jawaban Siswa',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
        const SizedBox(height: 5),
        _answerBox(
          !soal.penilaianEssayTersedia
              ? 'Snapshot jawaban percobaan ini tidak tersedia.'
              : jawaban.isEmpty
                  ? 'Tidak dijawab'
                  : jawaban,
        ),
        const SizedBox(height: 10),
        Text(
          'Nilai Esai: ${soal.nilaiEsai == null ? 'Belum dinilai' : '${formatSkor(soal.nilaiEsai!)} / ${formatSkor(soal.bobot)}'}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        if (soal.catatanGuru?.trim().isNotEmpty == true) ...[
          const SizedBox(height: 8),
          const Text(
            'Catatan Guru',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
          const SizedBox(height: 5),
          _answerBox(soal.catatanGuru!),
        ],
        if (detail.bolehMenilaiEssay && soal.penilaianEssayTersedia) ...[
          const SizedBox(height: 12),
          TextField(
            key: ValueKey('essay-score-$idSoal'),
            controller: _nilaiController(idSoal, soal),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: InputDecoration(
              labelText: 'Nilai (0–${formatSkor(soal.bobot)})',
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: ValueKey('essay-comment-$idSoal'),
            controller: _catatanController(idSoal, soal),
            minLines: 2,
            maxLines: 4,
            maxLength: 10000,
            decoration: const InputDecoration(
              labelText: 'Catatan guru (opsional)',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _savingSoalId == idSoal
                  ? null
                  : () => _simpanPenilaian(soal),
              icon: _savingSoalId == idSoal
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _savingSoalId == idSoal ? 'Menyimpan...' : 'Simpan Penilaian',
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _answerBox(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(text),
      );

  List<Widget> _opsiPilihanGanda(EvaluasiSoal soal) {
    const letters = ['A', 'B', 'C', 'D', 'E'];
    return [
      for (var index = 0; index < soal.opsi.length; index++)
        if (soal.opsi[index].trim().isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: index == soal.jawabanBenar
                  ? AppColors.greenLight
                  : index == soal.jawabanDipilih
                      ? AppColors.redLight
                      : AppColors.bg,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: index == soal.jawabanBenar
                    ? AppColors.green
                    : index == soal.jawabanDipilih
                        ? AppColors.red
                        : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Text('${letters[index]}.'),
                const SizedBox(width: 8),
                Expanded(child: Text(soal.opsi[index])),
                if (index == soal.jawabanBenar)
                  const Text(
                    'Kunci Jawaban',
                    style: TextStyle(
                      color: AppColors.green,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else if (index == soal.jawabanDipilih)
                  const Text(
                    'Pilihan Siswa',
                    style: TextStyle(
                      color: AppColors.red,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
    ];
  }
}
