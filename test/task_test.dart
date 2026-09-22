import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetool/data/local_json_file_store.dart';
import 'package:lifetool/data/workspace_repository.dart';
import 'package:lifetool/models/life_workspace.dart';
import 'package:lifetool/screens/task_page.dart';
import 'package:lifetool/services/life_assistant_insights.dart';

class _MemoryFileStore extends LocalJsonFileStore {
  final files = <String, String>{};

  @override
  bool get isSupported => true;

  @override
  Future<String?> readFile(String fileName) async => files[fileName];

  @override
  Future<void> writeFile(String fileName, String value) async {
    files[fileName] = value;
  }
}

void main() {
  test('assistant cards preserve task identity and prioritize overdue work', () {
    final workspace = LifeWorkspace(
      tasks: [
        LifeTask(
          id: 'task-later',
          title: 'Later',
          dueDate: DateTime.utc(2026, 9, 25),
          priority: 2,
        ),
        LifeTask(
          id: 'task-overdue',
          title: 'Overdue',
          dueDate: DateTime.utc(2026, 9, 20),
          priority: 0,
        ),
      ],
    );

    final cards = LifeAssistantInsights.cards(
      workspace,
      now: DateTime.utc(2026, 9, 22),
    );

    expect(cards.first.title, 'Overdue');
    expect(cards.first.recordId, 'task-overdue');
    expect(cards.first.action, 'complete');
  });

  testWidgets('task editor keeps a prefilled domain when creating a task', (tester) async {
    LifeTask? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<LifeTask>(
                  MaterialPageRoute(
                    builder: (_) => const TaskEditorPage(initialDomain: 'vehicle'),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '保养轮胎');
    await tester.tap(find.byKey(const Key('task-editor-save')));
    await tester.pumpAndSettle();

    expect(result?.title, '保养轮胎');
    expect(result?.domain, 'vehicle');
  });

  test('task records persist through the workspace repository', () async {
    final repository = WorkspaceRepository(fileStore: _MemoryFileStore());
    await repository.saveWorkspace(
      LifeWorkspace(tasks: [LifeTask(id: 'task-1', title: 'Water plants')]),
    );

    final loaded = await repository.loadWorkspace();
    expect(loaded.tasks.single.title, 'Water plants');
  });
}
