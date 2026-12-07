import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxbrief/app.dart';
import 'package:voxbrief/core/database/app_database.dart';
import 'package:voxbrief/core/di/injection_container.dart';
import 'package:voxbrief/features/notes/data/datasources/ai_remote_datasource.dart';
import 'package:voxbrief/features/notes/domain/entities/action_item.dart';
import 'package:voxbrief/features/notes/domain/entities/voice_note.dart';

void main() {
  late AppDatabase testDb;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    testDb = AppDatabase.forTesting(NativeDatabase.memory());
    await sl.reset();
    await initDependencies(databaseOverride: testDb);
  });

  tearDown(() async {
    await testDb.close();
  });

  Future<void> verifyShellAcrossViewport(
    WidgetTester tester,
    Size viewportSize,
  ) async {
    tester.view.physicalSize = viewportSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const VoxBriefApp());
    await tester.pumpAndSettle();

    expect(
      find.textContaining(RegExp(r'^Selamat (Pagi|Siang|Sore|Malam)$')),
      findsOneWidget,
    );
    expect(find.text('Semua Catatan'), findsOneWidget);
    expect(
      find.text(
        'Belum ada catatan suara.\nTekan tombol Rekam untuk memulai.',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.mic), findsOneWidget);

    await tester.tap(find.text('Semua Tugas'));
    await tester.pumpAndSettle();
    expect(find.text('Semua Tugas'), findsWidgets);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('AI Provider (Free Tier BYOK)'), findsOneWidget);
  }

  testWidgets('Responsive empty SQLite shell works on small phone (320x568)', (
    WidgetTester tester,
  ) async {
    await verifyShellAcrossViewport(tester, const Size(320, 568));
  });

  testWidgets('Responsive empty SQLite shell works on standard phone (412x915)',
      (WidgetTester tester) async {
    await verifyShellAcrossViewport(tester, const Size(412, 915));
  });

  testWidgets('Responsive empty SQLite shell works on tablet (800x1280)', (
    WidgetTester tester,
  ) async {
    await verifyShellAcrossViewport(tester, const Size(800, 1280));
  });

  testWidgets('API key dialog opens and closes cleanly without disposal error', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const VoxBriefApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Google Gemini API Key'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'test-key-123');
    expect(find.text('Test Connect'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    expect(find.text('Google Gemini API Key'), findsOneWidget);
  });

  testWidgets('Dark mode renders cleanly without hard-coded light text issues',
      (WidgetTester tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(const VoxBriefApp());
    await tester.pumpAndSettle();

    expect(find.text('Semua Catatan'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('AI Provider (Free Tier BYOK)'), findsOneWidget);
  });

  testWidgets('Manual task can be added and edited from Semua Tugas tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const VoxBriefApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Semua Tugas'));
    await tester.pumpAndSettle();

    // Tap '+' button to add manual task
    await tester.tap(find.byTooltip('Tambah tugas manual'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Deskripsi Tugas'),
      'Beli kopi susu',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Beli kopi susu'), findsOneWidget);

    // Edit the manual task
    await tester.tap(find.byTooltip('Edit tugas'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Deskripsi Tugas'),
      'Beli kopi arabika',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Beli kopi arabika'), findsOneWidget);
  });

  test('AiRemoteDataSourceImpl.parseAiResponseJson parses valid JSON', () {
    const raw = '''
```json
{
  "title": "Weekly Sync Notes",
  "category": "meeting",
  "transcript": "Let's ship VoxBrief on Friday.",
  "summary": "Team agreed to ship VoxBrief on Friday.",
  "key_points": ["Ship on Friday"],
  "action_items": [
    {
      "task": "Finalize APK build",
      "priority": "high",
      "due_date_hint": "Friday"
    }
  ]
}
```''';

    final parsed = AiRemoteDataSourceImpl.parseAiResponseJson(raw);
    expect(parsed.title, 'Weekly Sync Notes');
    expect(parsed.category, NoteCategory.meeting);
    expect(parsed.keyPoints, ['Ship on Friday']);
    expect(parsed.actionItems.length, 1);
    expect(parsed.actionItems.first.priority, ActionPriority.high);
    expect(parsed.actionItems.first.dueDateHint, 'Friday');
  });
}
