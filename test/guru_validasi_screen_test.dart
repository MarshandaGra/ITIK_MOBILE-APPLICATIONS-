import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itik_mobile/models/hasil_kuis.dart';
import 'package:itik_mobile/models/kelas_guru.dart';
import 'package:itik_mobile/models/user.dart';
import 'package:itik_mobile/providers/app_provider.dart';
import 'package:itik_mobile/screens/guru/guru_validasi_screen.dart';
import 'package:itik_mobile/services/api_client.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'user_id': 'U2',
      'user_role': 'guru',
    });
  });

  Future<AppProvider> createApp({http.Client? client}) async {
    final app = AppProvider(
      apiClient: client == null ? null : ApiClient(client: client),
    );
    await app.restoreSession();
    return app;
  }

  testWidgets('tabel nilai tampil pada layar lebar', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final app = await createApp();
    addTearDown(app.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: const MaterialApp(home: GuruValidasiScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daftar Nilai Siswa'), findsOneWidget);
    expect(find.byType(DataTable), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kelas master tampil walau belum memiliki hasil nilai',
      (tester) async {
    final app = await createApp();
    app.kelasGuruList.add(
      const KelasGuru(
        id: 'KLS003',
        namaKelas: 'TKJ 3',
        tingkat: 'X',
        totalSiswa: 0,
        totalMateri: 0,
        kuisAktif: 0,
        jumlahNilai: 0,
        rataNilai: null,
      ),
    );
    addTearDown(app.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: const MaterialApp(home: GuruValidasiScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('X TKJ 3'), findsOneWidget);
    expect(find.text('Kuis Aktif'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter kategori dan percobaan membatasi daftar nilai',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final app = await createApp();
    app.currentUser = AppUser(
      id: 'G001',
      nama: 'Guru',
      email: '',
      password: '',
      role: UserRole.guru,
    );
    app.hasilList.addAll([
      _hasil(id: '1', kategori: 'kuis harian', percobaan: 1, nilai: 65),
      _hasil(id: '2', kategori: 'ulangan', percobaan: 2, nilai: 85),
    ]);
    addTearDown(app.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: const MaterialApp(home: GuruValidasiScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Menampilkan 2 dari 2 data pengerjaan kuis siswa'),
      findsOneWidget,
    );

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    expect(find.text('Kuis Harian'), findsOneWidget);
    expect(find.text('Ulangan'), findsOneWidget);
    expect(find.text('Remedial'), findsWidgets);
    await tester.tap(find.text('Kuis Harian'));
    await tester.pumpAndSettle();
    expect(
      find.text('Menampilkan 1 dari 2 data pengerjaan kuis siswa'),
      findsOneWidget,
    );

    await tester.tap(find.byType(PopupMenuButton<String>).at(1));
    await tester.pumpAndSettle();
    expect(find.text('Ke-0'), findsNothing);
    for (var attempt = 1; attempt <= 10; attempt++) {
      expect(find.text('Ke-$attempt'), findsWidgets);
    }
    await tester.tap(find.text('Ke-1').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Menampilkan 1 dari 2 data pengerjaan kuis siswa'),
      findsOneWidget,
    );
    expect(find.text('Ke-1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter-kelulusan')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lulus'));
    await tester.pumpAndSettle();
    expect(
      find.text('Menampilkan 0 dari 2 data pengerjaan kuis siswa'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('filter-kelulusan')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tidak Lulus'));
    await tester.pumpAndSettle();
    expect(
      find.text('Menampilkan 1 dari 2 data pengerjaan kuis siswa'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter tanggal membuka pemilih dan memfilter tanggal dipilih',
      (tester) async {
    final app = await createApp();
    app.currentUser = AppUser(
      id: 'G001',
      nama: 'Guru',
      email: '',
      password: '',
      role: UserRole.guru,
    );
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    app.hasilList.addAll([
      _hasil(
        id: 'today',
        kategori: 'kuis harian',
        percobaan: 1,
        tanggal: _dateString(today),
      ),
      _hasil(
        id: 'yesterday',
        kategori: 'ulangan',
        percobaan: 1,
        tanggal: _dateString(yesterday),
      ),
    ]);
    addTearDown(app.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: const MaterialApp(home: GuruValidasiScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    expect(find.text('Semua'), findsWidgets);
    await tester.tap(find.text('Pilih tanggal...'));
    await tester.pumpAndSettle();

    expect(find.byType(CalendarDatePicker), findsOneWidget);
    await tester.tap(
      find
          .descendant(
            of: find.byType(CalendarDatePicker),
            matching: find.text('${today.day}'),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(
      find.text('Menampilkan 1 dari 2 data pengerjaan kuis siswa'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail hasil menampilkan evaluasi jawaban di ponsel',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final app = await createApp(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, endsWith('/guru/nilai/detail'));
        return http.Response(
          jsonEncode(_detailResponse()),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    app.hasilList.add(
      _hasil(id: 'detail', kategori: 'ulangan', percobaan: 1),
    );
    addTearDown(app.dispose);
    addTearDown(app.api.close);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: const MaterialApp(home: GuruValidasiScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (var attempt = 0;
        attempt < 5 && find.text('Lihat Detail').evaluate().isEmpty;
        attempt++) {
      await tester.drag(
        find.byType(ListView).first,
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
    }
    expect(find.text('Lihat Detail'), findsWidgets);
    final detailButton = find.text('Lihat Detail').first;
    await tester.ensureVisible(detailButton);
    await tester.pumpAndSettle();
    await tester.tap(detailButton);
    await tester.pumpAndSettle();

    expect(find.text('Detail Nilai Siswa'), findsOneWidget);
    expect(find.text('Data Siswa'), findsOneWidget);
    expect(find.text('Jawaban Benar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guru dapat menyimpan nilai esai dari detail pengerjaan',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    http.Request? gradingRequest;
    var essayGraded = false;
    final app = await createApp(
      client: MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode(
              _detailResponse(
                essay: true,
                allowed: !essayGraded,
                graded: essayGraded,
              ),
            ),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        gradingRequest = request;
        essayGraded = true;
        return http.Response(
          jsonEncode({
            'data': {
              'nilai': 80,
              'status_validasi': 'sudah divalidasi',
              'id_validator': 'G001',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    app.hasilList.add(
      _hasil(id: 'detail', kategori: 'ulangan', percobaan: 1)
        ..nilaiMenunggu = true
        ..bolehMenilaiEssay = true,
    );
    addTearDown(app.dispose);
    addTearDown(app.api.close);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: const MaterialApp(home: GuruValidasiScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Menunggu Penilaian'), findsOneWidget);
    expect(find.text('Remedial'), findsNothing);
    final gradeButton = find.text('Nilai Esai');
    await tester.ensureVisible(gradeButton);
    await tester.tap(gradeButton);
    await tester.pumpAndSettle();

    final scoreField = find.byKey(const ValueKey('essay-score-E1'));
    await tester.ensureVisible(scoreField);
    await tester.enterText(scoreField, '40');
    final commentField = find.byKey(const ValueKey('essay-comment-E1'));
    await tester.ensureVisible(commentField);
    await tester.enterText(commentField, 'Jawaban baik.');
    final saveButton = find.text('Simpan Penilaian');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(gradingRequest, isNotNull);
    expect(gradingRequest!.method, 'POST');
    expect(gradingRequest!.url.path, endsWith('/guru/nilai/detail/essay/E1'));
    expect(jsonDecode(gradingRequest!.body), {
      'nilai': 40.0,
      'catatan_guru': 'Jawaban baik.',
    });
    expect(app.hasilList.single.nilai, 80);
    expect(app.hasilList.single.nilaiMenunggu, isFalse);
    expect(app.hasilList.single.divalidasiGuru, isTrue);
    expect(find.text('Nilai akhir: 80'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Map<String, dynamic> _detailResponse({
  bool essay = false,
  bool allowed = false,
  bool graded = false,
}) =>
    {
      'data': {
        'id_validator': essay && !graded ? null : 'G001',
        'status_validasi':
            essay && !graded ? 'menunggu penilaian' : 'sudah divalidasi',
        'nilai': essay && !graded ? null : 80,
      },
      'boleh_menilai_essay': allowed,
      'evaluasi_soal': [
        {
          'id_soal': essay ? 'E1' : 'Q1',
          'tipe_soal': essay ? 'essay' : 'pilihan_ganda',
          'pertanyaan': essay ? 'Jelaskan konsepnya.' : 'Pilih jawaban benar.',
          'opsi_a': 'Pilihan A',
          'opsi_b': 'Pilihan B',
          'jawaban_benar': 'A',
          'jawaban_dipilih': 'A',
          'jawaban_teks': essay ? 'Jawaban dari siswa.' : null,
          'bobot': essay ? 50 : 100,
          'nilai_essay': graded ? 40 : null,
          'catatan_guru': null,
          'penilaian_essay_tersedia': essay,
        },
      ],
    };

HasilKuis _hasil({
  required String id,
  required String kategori,
  required int percobaan,
  double nilai = 80,
  String? tanggal,
}) =>
    HasilKuis(
      id: id,
      siswaId: 'S$id',
      siswa: 'Siswa $id',
      kuisId: 'K$id',
      kuis: 'Kuis $id',
      kategori: kategori,
      percobaanKe: percobaan,
      level: 'Mudah',
      nilai: nilai,
      kkm: 70,
      durasi: null,
      benar: 0,
      jawabanSiswa: const [],
      tanggal: tanggal ?? '2026-11-25',
    );

String _dateString(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
