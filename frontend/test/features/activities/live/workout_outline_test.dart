import 'package:dinatos_frontend/features/activities/live/workout_outline.dart';
import 'package:dinatos_frontend/models/activity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const names = {1: 'Squat', 2: 'Bench Press', 3: 'Row'};
  final exercises = [
    const ActivityExercise(exerciseId: 2, sets: [ActivitySet(uid: 1)]),
    const ActivityExercise(exerciseId: 1, sets: [ActivitySet(uid: 2, completed: false)]),
    const ActivityExercise(exerciseId: 2, sets: [ActivitySet(uid: 3)]),
  ];

  test('workout order keeps the order exercises were added in, duplicates included', () {
    final rows = buildOutline(
      exercises: exercises,
      names: names,
      order: OutlineOrder.workout,
      showDuplicates: true,
    );
    expect(rows.map((r) => r.name), ['Bench Press', 'Squat', 'Bench Press']);
    expect(rows.map((r) => r.workoutPosition), [0, 1, 2]);
  });

  test('hiding duplicates lists each exercise once, counting its copies', () {
    final rows = buildOutline(
      exercises: exercises,
      names: names,
      order: OutlineOrder.workout,
      showDuplicates: false,
    );
    expect(rows.map((r) => r.name), ['Bench Press', 'Squat']);
    expect(rows.first.timesAdded, 2);
    expect(rows.first.totalSets, 2);
    expect(rows.first.doneSets, 2);
    expect(rows.first.allDone, isTrue);
    expect(rows.last.allDone, isFalse);
  });

  test('A to Z sorts by name, ignoring case, keeping duplicates next to each other', () {
    final rows = buildOutline(
      exercises: exercises,
      names: names,
      order: OutlineOrder.alphabetical,
      showDuplicates: true,
    );
    expect(rows.map((r) => r.name), ['Bench Press', 'Bench Press', 'Squat']);
    expect(rows.map((r) => r.workoutPosition), [0, 2, 1]);
  });
}
