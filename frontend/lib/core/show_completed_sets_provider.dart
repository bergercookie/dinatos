import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'live_show_completed_sets';

/// Whether a live workout lists the sets already done. On by default, which
/// is how the live view has always looked; turning it off hides the done sets
/// from the exercises while the workout is running. Stored with plain
/// `shared_preferences`, like the other view options.
final showCompletedSetsProvider = StateNotifierProvider<ShowCompletedSetsNotifier, bool>(
  (ref) => ShowCompletedSetsNotifier(),
);

class ShowCompletedSetsNotifier extends StateNotifier<bool> {
  ShowCompletedSetsNotifier() : super(true) {
    _load();
  }

  Future<void> _load() async {
    try {
      final stored = (await SharedPreferences.getInstance()).getBool(_key);
      if (stored != null && mounted) state = stored;
    } catch (_) {
      // Storage unavailable: the default (shown) stays.
    }
  }

  Future<void> set(bool value) async {
    state = value;
    try {
      await (await SharedPreferences.getInstance()).setBool(_key, value);
    } catch (_) {
      // Best-effort: the choice still applies for this run.
    }
  }
}
