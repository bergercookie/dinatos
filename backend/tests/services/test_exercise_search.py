import pytest

from dinatos_backend.services.exercise_search import matches, normalize


@pytest.mark.parametrize(
    ("name", "query"),
    [
        ("Single-Leg Deadlift", "single leg"),
        ("Single Leg Deadlift", "singleleg"),
        ("Bench Press", "bench"),
        ("Bench Press", "BENCH press"),
        ("Bench Press", "bnch"),
        ("Dumbbell Row", "dumbell row"),
        ("Bench Press", "benck press"),
        ("Farmer's Carry", "farmers carry"),
        ("Café Squat", "cafe"),
        ("Squat", ""),
        ("Squat", "   "),
    ],
)
def test_matches(name: str, query: str) -> None:
    assert matches(name, query)


@pytest.mark.parametrize(
    ("name", "query"),
    [
        ("Bench Press", "squat"),
        ("Bench Press", "press bench row"),
        ("Row", "rowing machine"),
        ("Squat", "sq ats"),
    ],
)
def test_does_not_match(name: str, query: str) -> None:
    assert not matches(name, query)


def test_normalize_collapses_punctuation_and_accents() -> None:
    assert normalize("  Single--Leg  (Barbell)! ") == "single leg barbell"
    assert normalize("Crème brûlée") == "creme brulee"
