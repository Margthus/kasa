import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/services/device_status_service.dart';
import 'package:kasa/core/storage/kasa_storage_breakdown.dart';
import 'package:kasa/features/system_manager/presentation/system_manager_controller.dart';
import 'package:kasa/main.dart';

void main() {
  testWidgets('KASA dashboard renders telemetry bar, all 6 core systems and opens Paket Marketi',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          installedPackagesRepositoryProvider.overrideWith((ref) async => null),
          kasaStorageBreakdownProvider.overrideWith(
            (ref) async => const KasaStorageBreakdown(
              llmBytes: 2 * 1024 * 1024 * 1024,
              pdfBytes: 150 * 1024 * 1024,
              zimBytes: 512 * 1024 * 1024,
              mapsBytes: 300 * 1024 * 1024,
              otherBytes: 12 * 1024 * 1024,
            ),
          ),
          deviceTelemetryProvider.overrideWith(
            (ref) => Stream.value(
              const DeviceTelemetry(
                cpuPercent: 24,
                ramUsedGb: 11.2,
                ramTotalGb: 16.0,
                ramPercent: 70,
                storageUsedGb: 418.6,
                storageTotalGb: 512.0,
                storagePercent: 81.7,
                tempCelsius: 38.0,
                batteryPercent: 88,
                batteryCharging: true,
                gpsStatus: 'LOCK',
                gpsSatellites: 14,
                meshPeers: 4,
                isOnline: false,
              ),
            ),
          ),
        ],
        child: const KasaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KASA'), findsOneWidget);
    expect(find.text('Çevrimdışı Çekirdek Hazır'), findsNothing);
    expect(find.text('Ana Sayfa'), findsOneWidget);
    expect(find.text('AI'), findsOneWidget);
    expect(find.text('Harita'), findsOneWidget);
    expect(find.text('Kaynaklar'), findsOneWidget);
    expect(find.text('Ayarlar'), findsOneWidget);
    expect(find.text('24%'), findsOneWidget);
    expect(find.text('11.2 / 16.0 GB (70%)'), findsOneWidget);
    expect(find.text('418.6 / 512.0 GB (81.7%)'), findsOneWidget);
    expect(find.text('38°C'), findsOneWidget);
    expect(find.text('88%'), findsOneWidget);
    expect(find.text('LOCK (14 Sats)'), findsOneWidget);
    expect(find.text('4 PEERS'), findsOneWidget);
    expect(find.text('OFFLINE'), findsOneWidget);
    expect(find.text('DEPOLAMA DAĞILIMI'), findsOneWidget);
    expect(find.text('2.00 GB'), findsOneWidget);
    expect(find.text('150.0 MB'), findsOneWidget);
    expect(find.text('93.40 GB'), findsOneWidget);
    expect(find.text('Local AI'), findsOneWidget);
    expect(find.text('Knowledge Base'), findsOneWidget);
    expect(find.text('Offline Maps'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('System Manager'), 200);
    await tester.pumpAndSettle();

    expect(find.text('Survival Library'), findsOneWidget);
    expect(find.text('Personal Vault'), findsOneWidget);
    expect(find.text('System Manager'), findsOneWidget);

    await tester.tap(find.text('System Manager'));
    await tester.pumpAndSettle();

    expect(find.text('Kaynaklar'), findsWidgets);
    expect(find.text('Çevrimdışı Depolama'), findsOneWidget);
  });
}
