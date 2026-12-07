import 'kuis.dart';

enum StatusValidasi { menungguValidasi, divalidasi }

extension StatusValidasiX on StatusValidasi {
  String get label =>
      this == StatusValidasi.divalidasi ? 'Divalidasi' : 'Menunggu Validasi';
}

class HasilKuis {
  final String id;
  final String siswaId;
  final String siswa;
  final String? kelas;
  final List<String> kelasIds;
  final String kuisId;
  final String kuis;
  final String? idMapel;
  final String? namaMapel;
  final String kategori;
  final int percobaanKe;
  final int? totalSoal;
  final String level;
  double nilai;
  bool nilaiMenunggu;
  bool bolehMenilaiEssay;
  bool divalidasiGuru;
  double kkm;
  int? durasi; // detik
  int benar; // BARU: jumlah soal yang dijawab benar
  List<int>
      jawabanSiswa; // BARU: jawaban siswa per soal (index opsi, -1 = tidak dijawab)
  List<String> jawabanEsaiSiswa;
  bool remedial; // apakah pengerjaan ini adalah pengerjaan remedial
  bool remedialDitugaskan;
  bool remedialSelesai;
  String? idKuisRemedial;
  Kuis? kuisRemedial;
  bool remedialKuisTersedia;
  final String tanggal;
  StatusValidasi status;

  HasilKuis({
    required this.id,
    required this.siswaId,
    required this.siswa,
    this.kelas,
    this.kelasIds = const [],
    required this.kuisId,
    required this.kuis,
    this.idMapel,
    this.namaMapel,
    this.kategori = '',
    this.percobaanKe = 1,
    this.totalSoal,
    required this.level,
    required this.nilai,
    this.nilaiMenunggu = false,
    this.bolehMenilaiEssay = false,
    this.divalidasiGuru = false,
    required this.kkm,
    required this.durasi,
    required this.benar, // BARU
    required this.jawabanSiswa, // BARU
    this.jawabanEsaiSiswa = const [],
    this.remedial = false,
    this.remedialDitugaskan = false,
    this.remedialSelesai = false,
    this.idKuisRemedial,
    this.kuisRemedial,
    this.remedialKuisTersedia = false,
    required this.tanggal,
    this.status = StatusValidasi.menungguValidasi,
  });

  bool get dibawahKkm => nilai < kkm;
  String get statusLabel =>
      kkm > 0 && nilai >= kkm ? 'Lulus Otomatis' : status.label;
}

class HasilPengumpulanKuis {
  final String idMengerjakan;
  final double? nilai;

  const HasilPengumpulanKuis({
    required this.idMengerjakan,
    required this.nilai,
  });
}

class EvaluasiKuis {
  final bool tampilEvaluasi;
  final bool jawabanTersedia;
  final List<EvaluasiSoal> soal;
  final int? jumlahBenar;
  final int? jumlahSalah;
  final int? jumlahSoal;

  const EvaluasiKuis({
    required this.tampilEvaluasi,
    required this.soal,
    this.jawabanTersedia = true,
    this.jumlahBenar,
    this.jumlahSalah,
    this.jumlahSoal,
  });
}

class EvaluasiSoal {
  final String? idSoal;
  final String pertanyaan;
  final List<String> opsi;
  final int? jawabanBenar;
  final int? jawabanDipilih;
  final String jenis;
  final String jawabanTeks;
  final double bobot;
  final double? nilaiEsai;
  final String? catatanGuru;
  final String? gambarUrl;
  final bool penilaianEssayTersedia;

  const EvaluasiSoal({
    this.idSoal,
    required this.pertanyaan,
    required this.opsi,
    required this.jawabanBenar,
    required this.jawabanDipilih,
    required this.jenis,
    required this.jawabanTeks,
    required this.bobot,
    required this.nilaiEsai,
    required this.catatanGuru,
    required this.gambarUrl,
    this.penilaianEssayTersedia = false,
  });
}

class GuruNilaiDetail {
  final bool bolehMenilaiEssay;
  final String statusValidasi;
  final double? nilai;
  final List<EvaluasiSoal> soal;

  const GuruNilaiDetail({
    required this.bolehMenilaiEssay,
    required this.statusValidasi,
    required this.soal,
    this.nilai,
  });
}

String formatSkor(num value) {
  final score = value.toDouble();
  return score == score.roundToDouble()
      ? score.toInt().toString()
      : score
          .toStringAsFixed(2)
          .replaceFirst(RegExp(r'0+$'), '')
          .replaceFirst(RegExp(r'\.$'), '');
}
