import 'package:feedback_app/core/validators.dart';
import 'package:feedback_app/data/models/models.dart';
import 'package:feedback_app/data/services/csv_export_service.dart';
import 'package:feedback_app/data/services/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

FeedbackEntry entry({String owner = 'u1', String title = 'App crashed'}) =>
    FeedbackEntry(
      ownerUid: owner,
      ownerEmail: '$owner@example.com',
      user: const UserDetails(
          name: 'Asha Rao', email: 'asha@example.com', contact: '+919876543210'),
      issueTitle: title,
      severity: Severity.high,
      description: 'Tapped pay now and the screen went blank.',
      deviceInfo: 'Google Pixel 7 · Android 16',
      createdAt: DateTime(2026, 12, 6, 10, 30),
      media: const [
        MediaAttachment(
          localPath: '/data/a.jpg',
          publicUri: 'Download/RemoteWardFeedback/media/a.jpg',
          type: MediaType.image,
        ),
      ],
    );

void main() {
  group('Validators', () {
    test('email', () {
      expect(Validators.email('a@b.co'), isNull);
      expect(Validators.email('nope'), isNotNull);
      expect(Validators.email(''), isNotNull);
    });
    test('contact accepts formatted numbers', () {
      expect(Validators.contact('+91 98765 43210'), isNull);
      expect(Validators.contact('(044) 2345-6789'), isNull);
      expect(Validators.contact('123'), isNotNull);
      expect(Validators.contact('abcdefghij'), isNotNull);
    });
    test('description needs detail', () {
      expect(Validators.description('too short'), isNotNull);
      expect(Validators.description('This is long enough to be useful.'), isNull);
    });
  });

  group('CsvExportService', () {
    const csv = CsvExportService();

    test('has the required header order and one row per entry', () {
      final out = csv.build([entry(), entry(title: 'Login problem')]);
      expect(out.startsWith('﻿'), isTrue, reason: 'UTF-8 BOM for Excel');
      final firstLine = out.substring(1).split('\r\n').first;
      expect(firstLine,
          'Device Owner,User Details,Bug/Issue,User Device,Description and Media Links');
      expect('Severity: HIGH'.allMatches(out).length, 2);
      expect(out, contains('Download/RemoteWardFeedback/media/a.jpg'));
    });

    test('User Device shows the reporter device when given', () {
      final e = FeedbackEntry(
        ownerUid: 'u1',
        ownerEmail: 'o@x.com',
        user: const UserDetails(name: 'A', email: 'a@x.com', contact: '9876543210'),
        issueTitle: 't',
        description: 'd',
        deviceInfo: 'Google Pixel 7',
        issueDevice: 'iPhone 13, iOS 18',
        createdAt: DateTime(2026),
      );
      final out = const CsvExportService().build([e]);
      expect(out, contains('iPhone 13, iOS 18\n(collected on Google Pixel 7)'));
    });

    test('neutralises formula injection', () {
      expect(CsvExportService.sanitize('=HYPERLINK("x")'), "'=HYPERLINK(\"x\")");
      expect(CsvExportService.sanitize('+1'), "'+1");
      expect(CsvExportService.sanitize('@SUM(A1)'), "'@SUM(A1)");
      expect(CsvExportService.sanitize('Normal text'), 'Normal text');
    });
  });

  group('DatabaseService', () {
    late DatabaseService db;

    setUpAll(sqfliteFfiInit);
    setUp(() => db = DatabaseService(
        factory: databaseFactoryFfi, path: inMemoryDatabasePath));
    tearDown(() => db.close());

    test('binds exactly one device owner', () async {
      expect(await db.getOwner(), isNull);
      const owner =
          DeviceOwner(uid: 'u1', email: 'o@x.com', displayName: 'Owner');
      await db.bindOwner(owner);
      expect(await db.getOwner(), owner);
      expect(
        () => db.bindOwner(
            const DeviceOwner(uid: 'u2', email: 'b@x.com', displayName: 'B')),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('stores feedback with media and filters by owner', () async {
      final saved = await db.insertFeedback(entry());
      await db.insertFeedback(entry(owner: 'u2'));
      expect(saved.id, isNotNull);
      expect(saved.media.single.id, isNotNull);

      final mine = await db.getAllFeedback(ownerUid: 'u1');
      expect(mine, hasLength(1));
      expect(mine.single.media.single.publicUri,
          'Download/RemoteWardFeedback/media/a.jpg');
      expect(mine.single.severity, Severity.high);
      expect(mine.single.issueDevice, isNull);
      expect(await db.countFeedback(ownerUid: 'u1'), 1);
      expect(await db.countFeedback(), 2);
    });
  });
}
