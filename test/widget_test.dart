import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/features/system_manager/presentation/system_manager_controller.dart';
import 'package:kasa/main.dart';

void main() {
  testWidgets('KASA dashboard renders all 6 core systems and opens Paket Marketi',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          installedPackagesRepositoryProvider.overrideWith((ref) async => null),
        ],
        child: const KasaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KASA'), findsOneWidget);
    expect(find.text('Local AI'), findsOneWidget);
    expect(find.text('Knowledge Base'), findsOneWidget);
    expect(find.text('Offline Maps'), findsOneWidget);
    expect(find.text('Survival Library'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('System Manager'), 200);
    await tester.pumpAndSettle();

    expect(find.text('Personal Vault'), findsOneWidget);
    expect(find.text('System Manager'), findsOneWidget);

    await tester.tap(find.text('System Manager'));
    await tester.pumpAndSettle();

    expect(find.text('Paket Marketi'), findsOneWidget);
    expect(find.text('Çevrimdışı Depolama'), findsOneWidget);
  });
}
