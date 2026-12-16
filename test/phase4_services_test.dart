import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentley_app/core/services/biometric_service.dart';
import 'package:rentley_app/core/services/nid_ocr_service.dart';
import 'package:rentley_app/core/services/notification_service.dart';
import 'package:rentley_app/features/notifications/providers/notifications_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NidOcrService parsers', () {
    test('extracts 17-digit NID, Full Name, Father Name, and DOB', () {
      const sample = '''
Government of the People's Republic of Bangladesh
National ID Card
Name: KAMRUL HASSAN
Father's Name: Late Mahbubul Hassan
Date of Birth: 14 Oct 1992
ID NO: 19922695847000182
''';
      final result = NidOcrService.parseFrontText(sample);
      expect(result.nidNumber, '19922695847000182');
      expect(result.fullName, 'KAMRUL HASSAN');
      expect(result.fatherName, 'Late Mahbubul Hassan');
      expect(result.dateOfBirth, DateTime(1992, 10, 14));
      expect(result.fromRealOcr, isTrue);
    });

    test('extracts 10-digit Smart Card and 13-digit legacy NID with numeric DOB', () {
      const smartCard = '''
Name: TANIA SULTANA
Father Name: Md. Abdul Karim
Date of Birth: 05/03/1995
NID No: 1234567890
''';
      final smartRes = NidOcrService.parseFrontText(smartCard);
      expect(smartRes.nidNumber, '1234567890');
      expect(smartRes.fullName, 'TANIA SULTANA');
      expect(smartRes.fatherName, 'Md. Abdul Karim');
      expect(smartRes.dateOfBirth, DateTime(1995, 3, 5));

      const legacy13 = 'ID NO: 1990123456789';
      expect(NidOcrService.parseFrontText(legacy13).nidNumber, '1990123456789');
    });

    test('extracts Present Address from NID back text', () {
      const backSample = '''
Address: House 22, Road 11
Banani, Dhaka 1213
Blood Group: B+
Issue Date: 12 Jan 2020
''';
      final backRes = NidOcrService.parseBackText(backSample);
      expect(backRes.address, 'House 22, Road 11, Banani, Dhaka 1213');
    });

    test('never fills fake demo NID or KAMRUL HASSAN when printed digits are absent', () {
      const handwrittenOrBlank = 'My handwritten note without valid ID digits';
      final parsed = NidOcrService.parseFrontText(handwrittenOrBlank);
      expect(parsed.nidNumber, isEmpty);
      expect(parsed.fullName, isEmpty);
      expect(parsed.fatherName, isEmpty);
    });
  });

  group('InAppNotificationsNotifier', () {
    test('stores live reminder notifications cleanly even for non-demo accounts', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(inAppNotificationsProvider.notifier).addNotification(
            title: 'Reminder: Collect Rent',
            body: 'Rent Due • Scheduled for 10/12/2026',
          );

      final items = container.read(inAppNotificationsProvider);
      expect(items.any((n) => n.title == 'Reminder: Collect Rent'), isTrue);
    });
  });

  group('BiometricService & NotificationService test-safe fallbacks', () {
    test('BiometricService resolves cleanly without platform plugin', () async {
      final bio = BiometricService();
      final ok = await bio.authenticateForLeaseSigning(
        reason: 'Verify fingerprint to sign lease',
      );
      expect(ok, isTrue);
    });

    test('NotificationService completes cleanly without platform plugin', () async {
      final notifications = NotificationService();
      await notifications.initialize();
      await notifications.showReminderNotification(
        id: 101,
        title: 'Rent Due Tomorrow',
        body: '৳ 83,000 due for Gulshan Lakeview',
      );
    });
  });
}
