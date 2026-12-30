import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlog/app.dart';

void main() {
  testWidgets('PawLogApp renders with Material 3 theme', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PawLogApp()));
    expect(find.text('PawLog'), findsOneWidget);
  });
}
