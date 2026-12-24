import 'package:dinatos_frontend/features/exercises/exercise_search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('exerciseMatchesSearch', () {
    test('a hyphenated name is found by the same words with a space', () {
      expect(exerciseMatchesSearch('Single-Leg Deadlift', 'single leg'), isTrue);
      expect(exerciseMatchesSearch("Farmer's Carry", 'farmers carry'), isTrue);
    });

    test('spacing does not matter', () {
      expect(exerciseMatchesSearch('Single Leg Deadlift', 'singleleg'), isTrue);
    });

    test('one typo per longer word is forgiven', () {
      expect(exerciseMatchesSearch('Bench Press', 'bnch'), isTrue);
      expect(exerciseMatchesSearch('Dumbbell Row', 'dumbell row'), isTrue);
      expect(exerciseMatchesSearch('Bench Press', 'benck press'), isTrue);
      expect(exerciseMatchesSearch('Bench Press', 'bench pres'), isTrue);
    });

    test('accents and case are ignored', () {
      expect(exerciseMatchesSearch('Café Squat', 'CAFE'), isTrue);
    });

    test('an empty query matches everything', () {
      expect(exerciseMatchesSearch('Squat', ''), isTrue);
      expect(exerciseMatchesSearch('Squat', '   '), isTrue);
    });

    test('unrelated words do not match', () {
      expect(exerciseMatchesSearch('Bench Press', 'squat'), isFalse);
      expect(exerciseMatchesSearch('Bench Press', 'press bench row'), isFalse);
      expect(exerciseMatchesSearch('Row', 'rowing machine'), isFalse);
      expect(exerciseMatchesSearch('Squat', 'sq ats'), isFalse);
    });
  });

  test('normalizeForSearch folds punctuation and accents', () {
    expect(normalizeForSearch('  Single--Leg  (Barbell)! '), 'single leg barbell');
    expect(normalizeForSearch('Crème brûlée'), 'creme brulee');
  });
}
