import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itik_mobile/providers/app_provider.dart';
import 'package:itik_mobile/screens/guru/materi_form_screen.dart';
import 'package:itik_mobile/services/api_client.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('form materi memilih kelas dari API dan mengirim kelas terpilih',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var submittedClass = false;
    final app = AppProvider(
      apiClient: ApiClient(
        client: MockClient((request) async {
          if (request.url.path == '/api/guru/mapel') {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id_mapel': 'MP001',
                    'nama_mapel': 'Teknologi Informasi dan Komunikasi',
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/guru/kelas') {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id_kelas': 'K001',
                    'nama_kelas': 'TKJ 1',
                    'tingkat': 'X',
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/guru/materi') {
            expect(request.body, contains('name="id_kelas[0]"'));
            expect(request.body, contains('K001'));
            submittedClass = true;
            return http.Response(
              jsonEncode({
                'data': {
                  'id_materi': 'M001',
                  'judul': 'Materi Baru',
                  'id_kelas': ['K001'],
                  'kelas': ['X TKJ 1'],
                  'id_mapel': 'MP001',
                },
              }),
              201,
              headers: {'content-type': 'application/json'},
            );
          }
          throw StateError('Unexpected API request: ${request.url.path}');
        }),
      ),
    );
    addTearDown(app.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: const MaterialApp(home: MateriFormScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Pilih kelas'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Materi Baru');
    final dropdowns = find.byType(DropdownButtonFormField<String>);
    await tester.tap(dropdowns.at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teknologi Informasi dan Komunikasi').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('X TKJ 1').last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Simpan Materi'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan Materi'));
    await tester.pumpAndSettle();

    expect(submittedClass, isTrue);
    expect(tester.takeException(), isNull);
  });
}
