import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/tasks/application/task_controller.dart';
import 'package:momentum/features/tasks/domain/task.dart';

import '../../helpers/fakes.dart';

void main() {
  final now = DateTime(2026, 11, 29, 9);

  test('create, edit, complete and archive a task', () async {
    final c = (await buildDeps()).tasks;
    final task = Task.create(title: '  Read chapter 4 ', now: now);

    expect(await c.saveTask(task), isTrue);
    expect(c.visibleTasks.single.title, 'Read chapter 4');

    await c.saveTask(c.visibleTasks.single.copyWith(title: 'Read chapter 5'));
    expect(c.visibleTasks.single.title, 'Read chapter 5');

    await c.setDone(c.visibleTasks.single, true);
    expect(c.openTasks, isEmpty);
    expect(c.visibleTasks.single.status, TaskStatus.done);

    await c.archiveTask(c.visibleTasks.single);
    expect(c.visibleTasks, isEmpty);
  });

  test('subjects are not duplicated and filter works', () async {
    final c = (await buildDeps()).tasks;
    final maths = await c.createSubject('Maths');
    final again = await c.createSubject(' maths ');
    expect(again!.id, maths!.id);
    expect(c.subjects.length, 1);

    final physics = await c.createSubject('Physics');
    await c.saveTask(
      Task.create(title: 'Algebra', now: now, subjectId: maths.id),
    );
    await c.saveTask(
      Task.create(title: 'Optics', now: now, subjectId: physics!.id),
    );

    expect(c.visibleTasks.length, 2);
    c.setFilter(maths.id);
    expect(c.visibleTasks.map((t) => t.title), ['Algebra']);
  });

  test('open tasks are ordered by due date, undated last', () async {
    final c = (await buildDeps()).tasks;
    await c.saveTask(Task.create(title: 'No date', now: now));
    await c.saveTask(
      Task.create(title: 'Later', now: now, dueAt: DateTime(2026, 12, 20)),
    );
    await c.saveTask(
      Task.create(title: 'Soon', now: now, dueAt: DateTime(2026, 12, 1)),
    );
    expect(c.openTasks.map((t) => t.title), ['Soon', 'Later', 'No date']);
  });

  test('title validation', () {
    expect(TaskController.validateTitle(''), isNotNull);
    expect(TaskController.validateTitle('Read'), isNull);
    expect(TaskController.validateTitle('x' * 121), isNotNull);
  });
}
