import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'keep_screen_awake_during_workout';

/// Whether the screen stays on while a live workout is running. Off by
/// default. Stored with plain `shared_preferences`, like the theme choice:
/// nothing sensitive, and it must not depend on a keyring.
final keepScreenAwakeProvider = StateNotifierProvider<KeepScreenAwakeNotifier, bool>(
  (ref) => KeepScreenAwakeNotifier(),
);

class KeepScreenAwakeNotifier extends StateNotifier<bool> {
  KeepScreenAwakeNotifier() : super(false) {
    _load();
  }

  Future<void> _load() async {
    try {
      final stored = (await SharedPreferences.getInstance()).getBool(_key);
      if (stored != null && mounted) state = stored;
    } catch (_) {
      // Storage unavailable: the default (off) stays.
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
