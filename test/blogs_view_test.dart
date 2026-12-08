import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/presentation/views/blogs_view.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final width in [320.0, 768.0, 1440.0]) {
    testWidgets('Blog controls fit within a $width logical pixel pane',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = BhandarRepository(
          apiService: BhandarApiService(
        apiClient: ApiClient(
            baseUrl: 'http://localhost',
            httpClient: MockClient(
              (_) async =>
                  http.Response('{"blogs":[],"total":0,"pages":0}', 200),
            )),
      ));
      await tester.pumpWidget(RepositoryProvider.value(
        value: repository,
        child: const MaterialApp(
          localizationsDelegates: [quill.FlutterQuillLocalizations.delegate],
          home: Scaffold(body: BlogsView()),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('New blog').hitTestable(), findsOneWidget);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      expect(find.text('Refresh').hitTestable(), findsOneWidget);
      await tester.tap(find.text('New blog'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Create blog draft'), findsOneWidget);
      expect(find.text('Save draft').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Create blog draft'), findsNothing);
    });
  }
}
