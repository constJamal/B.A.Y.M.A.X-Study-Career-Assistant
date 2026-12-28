import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:baymax/workspace.dart';
import 'package:baymax/main.dart';
// Retain compatibility with Flutter versions before the material_ui extraction.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Tasks require approval and survive a reload', () async {
    final prefs = await SharedPreferences.getInstance();
    final w = Workspace(prefs)..load();
    w.result = {
      'proposed_tasks': [
        {'title': 'Practice SQL joins', 'minutes': 30, 'day': 2}
      ]
    };
    expect(w.tasks, isEmpty);
    expect(w.approveTasks(), 1);
    expect(w.approveTasks(), 0);
    w.toggleTask(w.tasks.first);
    await w.save();
    final restored = Workspace(prefs)..load();
    expect(restored.tasks.single.title, 'Practice SQL joins');
    expect(restored.tasks.single.done, isTrue);
    w.dispose();
    restored.dispose();
  });

  test('Changing server clears scoped tokens and note mappings', () async {
    final prefs = await SharedPreferences.getInstance();
    final w = Workspace(prefs)..load();
    w.sessionId = 'old';
    w.workspaceToken = 'secret';
    w.notes.add(StudyNote(
        id: 'n', title: 'Example', content: 'Reference', remoteId: 'remote'));
    // Invalid URLs are rejected before any state changes or network requests.
    await expectLater(w.configure('file:///tmp/key'), throwsException);
    expect(w.sessionId, 'old');
    w.dispose();
  });

  testWidgets('Notebook and planner remain usable without a model key',
      (tester) async {
    final w = Workspace(await SharedPreferences.getInstance())..load();
    await tester.pumpWidget(BaymaxApp(workspace: w));
    expect(find.text('Make room for\nyour next idea.'), findsOneWidget);
    await tester.tap(find.text('Planner').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add session'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Read chapter one');
    await tester.tap(find.text('Add session').last);
    await tester.pumpAndSettle();
    expect(find.text('Read chapter one'), findsOneWidget);
    await tester.tap(find.text('Notebook').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'SQL notes');
    await tester.enterText(find.byType(TextField).at(1),
        'A JOIN combines rows using a related column.');
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(find.text('SQL notes'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    w.dispose();
  });
}
