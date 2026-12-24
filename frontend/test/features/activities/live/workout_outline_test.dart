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

  test('the row indices point at each copy of the exercise in the workout', () {
    final shown = buildOutline(
      exercises: exercises,
      names: names,
      order: OutlineOrder.workout,
      showDuplicates: true,
    );
    expect(shown.map((r) => r.indices), [
      [0],
      [1],
      [2],
    ]);
    final hidden = buildOutline(
      exercises: exercises,
      names: names,
      order: OutlineOrder.workout,
      showDuplicates: false,
    );
    expect(hidden.first.indices, [0, 2]);
  });

  test('completing all sets ticks every set of every copy, filling suggested values', () {
    const list = [
      ActivityExercise(
        exerciseId: 2,
        sets: [
          ActivitySet(uid: 1, suggestedReps: 8),
          ActivitySet(uid: 2, reps: 5, completed: false),
        ],
      ),
      ActivityExercise(exerciseId: 1, sets: [ActivitySet(uid: 3)]),
      ActivityExercise(exerciseId: 2, sets: [ActivitySet(uid: 4, suggestedDurationSeconds: 30)]),
    ];
    final updated = withAllSetsDone(list, const [0, 2], done: true);
    expect(updated.keys, unorderedEquals([0, 2]));
    final first = updated[0]!.sets;
    expect(first.every((s) => s.completed), isTrue);
    expect(first[0].reps, 8);
    expect(first[1].reps, 5);
    expect(updated[2]!.sets.single.durationSeconds, 30);
    expect(updated[2]!.sets.single.reps, isNull);
  });

  test('undoing clears completion on every set and leaves the values in place', () {
    const list = [
      ActivityExercise(exerciseId: 2, sets: [ActivitySet(uid: 1, reps: 8, completed: true)]),
    ];
    final updated = withAllSetsDone(list, const [0], done: false);
    expect(updated[0]!.sets.single.completed, isFalse);
    expect(updated[0]!.sets.single.reps, 8);
  });
}
