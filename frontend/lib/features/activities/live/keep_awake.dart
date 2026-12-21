import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/keep_awake_provider.dart';
import 'live_session.dart';

/// Keeps the screen awake while a live workout is running and the person has
/// asked for it in Settings. The lock is released when the workout ends, the
/// option is turned off, or this screen goes away.
class KeepAwakeDuringWorkout extends ConsumerStatefulWidget {
  const KeepAwakeDuringWorkout({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<KeepAwakeDuringWorkout> createState() => _KeepAwakeDuringWorkoutState();
}

class _KeepAwakeDuringWorkoutState extends ConsumerState<KeepAwakeDuringWorkout> {
  bool? _applied;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _apply(_wanted());
    });
  }

  bool _wanted() => ref.read(keepScreenAwakeProvider) && ref.read(liveActivityProvider) != null;

  void _apply(bool on) {
    if (_applied == on) return;
    _applied = on;
    // Not supported everywhere (or refused by the browser): then the screen
    // simply turns off as usual.
    unawaited(_setLock(on));
  }

  static Future<void> _setLock(bool on) async {
    try {
      if (on) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(keepScreenAwakeProvider, (_, __) => _apply(_wanted()));
    ref.listen<Object?>(liveActivityProvider, (_, __) => _apply(_wanted()));
    return widget.child;
  }

  @override
  void dispose() {
    if (_applied ?? false) unawaited(_setLock(false));
    super.dispose();
  }
}
