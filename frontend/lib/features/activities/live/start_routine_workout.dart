import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../models/routine.dart';
import 'live_session.dart';

/// Starts a live workout pre-filled from [routine] and opens it.
///
/// [plannedWorkoutId] and [title] come from a calendar entry (see
/// `startPlannedWorkout`).
///
/// A workout already under way is never silently clobbered (the "Start
/// workout" button resumes it instead): the person chooses between carrying
/// on with it and replacing it with this routine.
///
/// Returns whether it navigated to the live workout (started, or resumed the
/// current one); false when the person dismissed the "already in progress"
/// dialog and nothing happened.
/// Asks before a new workout replaces one still under way. Returns true when
/// the caller may start its workout (nothing was in progress, or the user chose
/// to discard it); null when dismissed; and false when "Resume current" was
/// chosen, which has already taken the user to the workout in progress.
Future<bool?> confirmDiscardInProgress(
  BuildContext context,
  WidgetRef ref, {
  required String message,
}) async {
  final session = ref.read(liveActivityProvider);
  if (session == null || session.endedAt != null) return true;
  final replace = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Workout already in progress'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Resume current'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Discard and start'),
        ),
      ],
    ),
  );
  // Dismissed (null): do nothing at all.
  if (replace == null || !context.mounted) return null;
  if (!replace) {
    context.go('/activities/live');
    return false;
  }
  return true;
}

Future<bool> startWorkoutFromRoutine(
  BuildContext context,
  WidgetRef ref,
  Routine routine, {
  int? plannedWorkoutId,
  String? title,
}) async {
  final mayStart = await confirmDiscardInProgress(
    context,
    ref,
    message: 'Starting "${routine.name}" will discard the workout you are currently doing.',
  );
  // "Resume current" already navigated to the workout in progress, so that
  // counts as handled (true); only a dismissal starts nothing.
  if (mayStart != true) return mayStart == false;
  if (!context.mounted) return false;

  ref
      .read(liveActivityProvider.notifier)
      .startFromRoutine(routine, plannedWorkoutId: plannedWorkoutId, title: title);
  context.go('/activities/live');
  return true;
}
