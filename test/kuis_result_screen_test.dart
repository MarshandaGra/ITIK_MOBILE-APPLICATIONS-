import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itik_mobile/models/kuis.dart';
import 'package:itik_mobile/providers/app_provider.dart';
import 'package:itik_mobile/screens/siswa/kuis_result_screen.dart';
import 'package:itik_mobile/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'hanya menampilkan pilihan siswa jika jawabannya berbeda dari kunci',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppProvider();
    addTearDown(app.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: MaterialApp(
          home: KuisResultScreen(
            kuis: Kuis(
              id: 'K001',
              judul: 'Kuis Perangkat Komputer',
              materiId: '',
              level: 'mudah',
              oleh: 'Guru',
              tanggal: '',
              waktu: 10,
              kkm: 75,
              soal: [
                Soal(
                  pertanyaan: 'Perangkat keras yang menjadi otak komputer?',
                  opsi: const ['RAM', 'CPU', 'Monitor', 'Keyboard'],
                  jawaban: 1,
                ),
                Soal(
                  pertanyaan: 'Alat untuk menampilkan hasil visual?',
                  opsi: const ['Printer', 'Speaker', 'Monitor', 'Mouse'],
                  jawaban: 2,
                ),
              ],
            ),
            nilai: 0,
            benar: 1,
            salah: 1,
            jawabanSiswa: const [2, 2],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Evaluasi Soal'), findsOneWidget);
    expect(find.text('Soal #1 (Bobot: 100%)'), findsOneWidget);
    expect(find.text('Soal #2 (Bobot: 100%)'), findsOneWidget);
    expect(find.text('Perangkat keras yang menjadi otak komputer?'),
        findsOneWidget);
    expect(find.text('Alat untuk menampilkan hasil visual?'), findsOneWidget);
    expect(find.text('Kunci Jawaban'), findsNWidgets(2));
    expect(find.text('Pilihan Kamu'), findsOneWidget);
  });

  testWidgets('ringkasan hasil memakai jumlah dari evaluasi server',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppProvider(
      apiClient: ApiClient(
        client: _RecordingClient((request) async => http.StreamedResponse(
              Stream.value(utf8.encode(jsonEncode({
                'data': {
                  'tampil_evaluasi': true,
                  'jumlah_benar': 1,
                  'jumlah_salah': 1,
                  'jumlah_soal': 2,
                  'soal': [
                    {
                      'pertanyaan': 'Soal benar',
                      'tipe_soal': 'pilihan_ganda',
                      'opsi_a': 'A',
                      'opsi_b': 'B',
                      'jawaban_benar': 'A',
                      'jawaban_dipilih': 'A',
                      'bobot': 50,
                    },
                    {
                      'pertanyaan': 'Soal salah',
                      'tipe_soal': 'pilihan_ganda',
                      'opsi_a': 'A',
                      'opsi_b': 'B',
                      'jawaban_benar': 'A',
                      'jawaban_dipilih': 'B',
                      'bobot': 50,
                    },
                  ],
                },
              }))),
              200,
              request: request,
            )),
      ),
    );
    addTearDown(app.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: MaterialApp(
          home: KuisResultScreen(
            kuis: Kuis(
              id: 'K002',
              judul: 'Kuis Internet',
              materiId: '',
              level: 'sedang',
              oleh: 'Guru',
              tanggal: '',
              waktu: 10,
              kkm: 75,
              soal: const [],
              soalCount: 2,
            ),
            nilai: 50,
            benar: 0,
            salah: 2,
            jawabanSiswa: const [],
            attemptId: '51',
            serverGraded: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('result-correct-count')))
            .data,
        '1');
    expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('result-wrong-count')))
            .data,
        '1');
    expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('result-total-count')))
            .data,
        '2');
  });

  testWidgets('esai API tidak ditandai salah atau dihitung sebagai PG',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppProvider(
      apiClient: ApiClient(
        client: _RecordingClient((request) async => http.StreamedResponse(
              Stream.value(utf8.encode(jsonEncode({
                'data': {
                  'tampil_evaluasi': true,
                  'jumlah_benar': 0,
                  'jumlah_salah': 0,
                  'jumlah_soal': 1,
                  'soal': [
                    {
                      'pertanyaan': 'Jelaskan fungsi RAM.',
                      'tipe_soal': 'essay',
                      'jawaban_teks': 'Menyimpan data sementara.',
                      'bobot': 100,
                    },
                  ],
                },
              }))),
              200,
              request: request,
            )),
      ),
    );
    addTearDown(app.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: MaterialApp(
          home: KuisResultScreen(
            kuis: Kuis(
              id: 'K003',
              judul: 'Kuis Esai',
              materiId: '',
              level: 'sedang',
              oleh: 'Guru',
              tanggal: '',
              waktu: 10,
              kkm: 75,
              soal: const [],
              soalCount: 1,
            ),
            nilai: null,
            benar: 0,
            salah: 1,
            jawabanSiswa: const [],
            attemptId: '52',
            serverGraded: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Jelaskan fungsi RAM.'), findsOneWidget);
    expect(find.text('Menyimpan data sementara.'), findsOneWidget);
    expect(find.text('Menunggu Penilaian'), findsWidgets);
    expect(find.text('Jawaban Salah'), findsNothing);
    expect(find.text('PG Salah'), findsNothing);
    expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('result-total-count')))
            .data,
        '1');
  });
}

class _RecordingClient extends http.BaseClient {
  _RecordingClient(this.handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
      handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      handler(request);

  @override
  void close() {}
}
