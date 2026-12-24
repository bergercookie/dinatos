import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_tokens.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../models/activity.dart';
import '../../../models/exercise.dart';
import '../../exercises/exercises_providers.dart';
import 'live_session.dart';

/// How the outline lists the workout's exercises.
enum OutlineOrder { workout, alphabetical }

/// One row of the outline: an exercise, how many times it was added, and how
/// many of its sets are done.
class OutlineEntry {
  const OutlineEntry({
    required this.name,
    required this.workoutPosition,
    required this.timesAdded,
    required this.doneSets,
    required this.totalSets,
    required this.indices,
  });

  final String name;

  /// Where each copy of this exercise sits in the workout, in workout order.
  final List<int> indices;

  /// Zero-based place of the first time this exercise was added.
  final int workoutPosition;

  /// How many exercises of the workout are this one (1 = no duplicate).
  final int timesAdded;
  final int doneSets;
  final int totalSets;

  bool get allDone => totalSets > 0 && doneSets == totalSets;
}

/// Builds the outline rows for [exercises] from the workout's point of view.
///
/// Each exercise appears once per distinct exercise id, carrying how many
/// times it was added and the sets of all its copies combined. With
/// [showDuplicates] off, that single row is what the outline shows; with it on,
/// every added exercise gets its own row, so a repeated exercise is listed
/// again. [order] decides the sequence: the workout's own order, or A-Z by
/// name (ties keep the workout order).
List<OutlineEntry> buildOutline({
  required List<ActivityExercise> exercises,
  required Map<int, String> names,
  required OutlineOrder order,
  required bool showDuplicates,
}) {
  String nameOf(int exerciseId) => names[exerciseId] ?? '#$exerciseId';

  final counts = <int, int>{};
  for (final e in exercises) {
    counts[e.exerciseId] = (counts[e.exerciseId] ?? 0) + 1;
  }

  final rows = <OutlineEntry>[];
  if (showDuplicates) {
    for (var i = 0; i < exercises.length; i++) {
      final e = exercises[i];
      rows.add(
        OutlineEntry(
          name: nameOf(e.exerciseId),
          workoutPosition: i,
          timesAdded: counts[e.exerciseId]!,
          doneSets: e.completedSets.length,
          totalSets: e.sets.length,
          indices: [i],
        ),
      );
    }
  } else {
    final seen = <int, int>{};
    for (var i = 0; i < exercises.length; i++) {
      final id = exercises[i].exerciseId;
      final first = seen.putIfAbsent(id, () => i);
      if (first != i) continue;
      final copies = [
        for (final e in exercises)
          if (e.exerciseId == id) e,
      ];
      rows.add(
        OutlineEntry(
          name: nameOf(id),
          workoutPosition: i,
          timesAdded: counts[id]!,
          doneSets: copies.fold(0, (sum, e) => sum + e.completedSets.length),
          totalSets: copies.fold(0, (sum, e) => sum + e.sets.length),
          indices: [
            for (var k = 0; k < exercises.length; k++)
              if (exercises[k].exerciseId == id) k,
          ],
        ),
      );
    }
  }

  if (order == OutlineOrder.alphabetical) {
    rows.sort((a, b) {
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return byName != 0 ? byName : a.workoutPosition.compareTo(b.workoutPosition);
    });
  }
  return rows;
}

/// Every set of the exercises at [indices] ticked off as done (or all
/// unticked, when [done] is false). A set left empty takes the routine's
/// suggested reps or duration, as the set's own tick does; its weight and
/// distance stay as they were. Returns the updated exercises, by index.
Map<int, ActivityExercise> withAllSetsDone(
  List<ActivityExercise> exercises,
  List<int> indices, {
  required bool done,
}) {
  return {
    for (final i in indices)
      i: exercises[i].copyWith(
        sets: [
          for (final set in exercises[i].sets)
            done
                ? set.copyWith(
                    completed: true,
                    reps: set.reps ?? set.suggestedReps,
                    durationSeconds: set.durationSeconds ?? set.suggestedDurationSeconds,
                  )
                : set.copyWith(completed: false),
        ],
      ),
  };
}

/// A separate page listing the live workout's exercises, so a long session can
/// be scanned without scrolling the workout itself.
class WorkoutOutlineScreen extends ConsumerStatefulWidget {
  const WorkoutOutlineScreen({super.key});

  @override
  ConsumerState<WorkoutOutlineScreen> createState() => _WorkoutOutlineScreenState();
}

class _WorkoutOutlineScreenState extends ConsumerState<WorkoutOutlineScreen> {
  OutlineOrder _order = OutlineOrder.workout;
  bool _showDuplicates = true;

  /// Ticks every set of the row's exercise (all its copies) done, or unticks
  /// them all when they are already all done.
  void _toggleAllSets(OutlineEntry row) {
    final session = ref.read(liveActivityProvider);
    if (session == null) return;
    final updated = withAllSetsDone(session.exercises, row.indices, done: !row.allDone);
    final notifier = ref.read(liveActivityProvider.notifier);
    for (final entry in updated.entries) {
      notifier.updateExerciseAt(entry.key, entry.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(liveActivityProvider);
    final catalog = ref.watch(exerciseListProvider).valueOrNull ?? const <Exercise>[];
    final names = {
      for (final e in catalog)
        if (e.id != null) e.id!: e.name,
    };
    final rows = session == null
        ? const <OutlineEntry>[]
        : buildOutline(
            exercises: session.exercises,
            names: names,
            order: _order,
            showDuplicates: _showDuplicates,
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout outline'),
        actions: [
          PopupMenuButton<OutlineOrder>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort),
            initialValue: _order,
            onSelected: (value) => setState(() => _order = value),
            itemBuilder: (context) => const [
              PopupMenuItem(value: OutlineOrder.workout, child: Text('Workout order')),
              PopupMenuItem(value: OutlineOrder.alphabetical, child: Text('A to Z')),
            ],
          ),
        ],
      ),
      body: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show duplicate exercises'),
              subtitle: const Text('List an exercise again for each time it was added'),
              value: _showDuplicates,
              onChanged: (value) => setState(() => _showDuplicates = value),
            ),
            const Divider(),
            if (session == null || rows.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Center(child: Text('No exercises in this workout yet.')),
              ),
            for (final row in rows) _OutlineRow(entry: row, onToggle: () => _toggleAllSets(row)),
          ],
        ),
      ),
    );
  }
}

class _OutlineRow extends StatelessWidget {
  const _OutlineRow({required this.entry, required this.onToggle});

  final OutlineEntry entry;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: IconButton(
        tooltip: entry.allDone ? 'Undo all sets' : 'Complete all sets',
        onPressed: entry.totalSets == 0 ? null : onToggle,
        icon: Icon(
          entry.allDone ? Icons.check_circle : Icons.radio_button_unchecked,
          color: entry.allDone ? Colors.green.shade600 : scheme.onSurfaceVariant,
        ),
      ),
      title: Text(entry.name),
      subtitle: Text(
        '${entry.doneSets} of ${entry.totalSets} ${entry.totalSets == 1 ? 'set' : 'sets'} done',
      ),
      trailing: entry.timesAdded > 1
          ? Chip(label: Text('×${entry.timesAdded}'), visualDensity: VisualDensity.compact)
          : null,
    );
  }
}
