import 'package:dinatos_frontend/core/keep_awake_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('off by default, and a choice is remembered across launches', () async {
    SharedPreferences.setMockInitialValues({});
    final first = ProviderContainer();
    addTearDown(first.dispose);
    expect(first.read(keepScreenAwakeProvider), isFalse);

    await first.read(keepScreenAwakeProvider.notifier).set(true);
    expect(first.read(keepScreenAwakeProvider), isTrue);

    // A new app run reads the stored choice back.
    final second = ProviderContainer();
    addTearDown(second.dispose);
    second.read(keepScreenAwakeProvider);
    await Future<void>.delayed(Duration.zero);
    expect(second.read(keepScreenAwakeProvider), isTrue);
  });
}
