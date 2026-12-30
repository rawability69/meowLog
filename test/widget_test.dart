// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlog/app.dart';
import 'package:pawlog/core/providers/database_providers.dart';
import 'package:pawlog/features/medications/domain/notification_service.dart';
import 'package:pawlog/features/medications/providers/medications_providers.dart';

import 'test_helpers.dart';

void main() {
  testWidgets('PawLogApp renders HomeShell with 4 navigation tabs',
      (tester) async {
    final db = createTestDatabase();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider
              .overrideWithValue(NoOpNotificationService()),
        ],
        child: const PawLogApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsWidgets);
    expect(find.text('Timeline'), findsOneWidget);
    expect(find.text('Pets'), findsOneWidget);
    expect(find.text('Scanner'), findsOneWidget);
    expect(find.text('Welcome to PawLog'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  });
}
