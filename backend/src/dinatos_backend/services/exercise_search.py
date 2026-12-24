"""Forgiving exercise-name search: "single leg" finds "Single-Leg Deadlift".

The rule, shared with the frontend's `exercise_search.dart` (keep the two in
step):

* Both sides are normalised: accents stripped, lowercased, and every run of
  non-alphanumeric characters (hyphens, apostrophes, punctuation) becomes one
  space.
* Every word of the query must match some word of the name -- either as a
  substring, or within one typo for words of four or more letters.
* A query with its spaces removed also matches a name with its spaces removed,
  so "singleleg" finds "Single Leg".
"""

import re
import unicodedata

_NON_ALNUM = re.compile(r"[^a-z0-9]+")
_TYPO_MIN_LENGTH = 4


def normalize(text: str) -> str:
    decomposed = unicodedata.normalize("NFKD", text)
    ascii_only = decomposed.encode("ascii", "ignore").decode("ascii")
    return _NON_ALNUM.sub(" ", ascii_only.lower()).strip()


def _edit_distance_at_most_one(a: str, b: str) -> bool:
    if abs(len(a) - len(b)) > 1:
        return False
    if len(a) == len(b):
        return sum(x != y for x, y in zip(a, b, strict=True)) <= 1
    short, long = (a, b) if len(a) < len(b) else (b, a)
    return any(long[:i] + long[i + 1 :] == short for i in range(len(long)))


def _word_matches(query_word: str, name: str, name_words: list[str]) -> bool:
    if query_word in name:
        return True
    if len(query_word) < _TYPO_MIN_LENGTH:
        return False
    return any(_edit_distance_at_most_one(query_word, word) for word in name_words)


def matches(name: str, query: str) -> bool:
    """Whether the exercise [name] answers the search [query]."""
    needle = normalize(query)
    if not needle:
        return True
    haystack = normalize(name)
    name_words = haystack.split()
    if needle.replace(" ", "") in haystack.replace(" ", ""):
        return True
    return all(_word_matches(word, haystack, name_words) for word in needle.split())
