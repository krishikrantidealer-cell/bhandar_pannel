import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/models/product_model.dart';
import 'package:bhandar_pannel/presentation/widgets/featured_layout_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository implements BhandarRepository {
  List<String>? savedIds;

  @override
  Future<({String revision, List<ProductModel> products})>
      getFeaturedLayout() async => (
            revision: 'initial',
            products: [
              ProductModel.fromJson({'_id': 'a', 'title': 'First product'}),
              ProductModel.fromJson({'_id': 'b', 'title': 'Second product'}),
            ],
          );

  @override
  Future<void> saveFeaturedLayout(String revision, List<String> ids) async {
    expect(revision, 'initial');
    savedIds = ids;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('featured arrangement saves the order shown in the dialog',
      (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (context) {
          return TextButton(
            onPressed: () => showDialog<bool>(
              context: context,
              builder: (_) => FeaturedLayoutDialog(repository: repository),
            ),
            child: const Text('Open arranger'),
          );
        }),
      ),
    ));
    await tester.tap(find.text('Open arranger'));
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save order');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'Second');
    await tester.pump();
    expect(find.text('First product'), findsNothing);
    expect(find.byTooltip('Move up'), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    await tester.tap(find.byTooltip('Move up').last);
    await tester.pump();
    expect(tester.getTopLeft(find.text('Second product')).dy,
        lessThan(tester.getTopLeft(find.text('First product')).dy));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repository.savedIds, ['b', 'a']);
    expect(find.byType(FeaturedLayoutDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
