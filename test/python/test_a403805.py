"""Tests for src/python/a403805.py; run with: python -m unittest discover -s test/python"""

import os
import sys
import unittest
from itertools import combinations
from math import gcd

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "src", "python"))

import a403805

# The OEIS DATA section
OEIS_80 = [
    1, 2, 2, 3, 3, 3, 3, 4, 5, 5, 5, 5, 5, 5, 5, 6, 6, 7, 7, 7, 7, 7, 7, 7, 7, 7, 8, 8, 8, 8, 8, 9, 9, 9, 9, 9,
    9, 9, 9, 9, 9, 9, 9, 9, 10, 10, 10, 10, 11, 11, 11, 11, 11, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12,
    12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 13]

# Four elements in place of three; the first 59 terms were also computed as integer programs with OR-Tools CP-SAT
FOUR_40 = [
    1, 2, 3, 4, 4, 5, 5, 6, 7, 7, 7, 8, 8, 8, 8, 9, 9, 10, 10, 10, 11, 11, 11, 12, 13, 13, 13, 14, 14, 14, 14,
    14, 14, 14, 15, 16, 16, 16, 16, 16]


def is_clique(t):
    return len({gcd(x, y) for x, y in combinations(t, 2)}) == 1


def by_definition(r, n):
    """The largest size, by trying all subsets of {1..n}."""
    bad = [sum(1 << x for x in t) for t in combinations(range(n), r) if is_clique([x + 1 for x in t])]
    return max(bin(s).count("1") for s in range(1 << n) if all(s & b != b for b in bad))


class A403805Test(unittest.TestCase):

    def test_oeis_data(self):
        self.assertEqual(a403805.gcd_clique_free_list(3, 80), OEIS_80)

    def test_single_term(self):
        self.assertEqual([a403805.a403805(n) for n in (1, 9, 25, 80)], [1, 5, 7, 13])

    def test_four_elements(self):
        self.assertEqual(a403805.gcd_clique_free_list(4, 40), FOUR_40)

    def test_definition(self):
        for r in (3, 4, 5):
            self.assertEqual(a403805.gcd_clique_free_list(r, 13), [by_definition(r, n) for n in range(1, 14)], r)

    def test_subsets(self):
        for r, n in ((3, 9), (3, 25), (3, 80), (4, 40), (5, 25)):
            s = a403805.gcd_clique_free_subset(r, n)
            self.assertEqual(len(s), a403805.gcd_clique_free_list(r, n)[-1])
            self.assertEqual(s, sorted(set(s)))
            self.assertTrue(1 <= s[0] and s[-1] <= n)
            self.assertFalse(any(map(is_clique, combinations(s, r))))

    def test_invalid_arguments(self):
        for f in (a403805.gcd_clique_free_list, a403805.gcd_clique_free_subset):
            for r, n in ((2, 5), (3, 0), (3, 2.5), (3.5, 4)):
                self.assertRaises(ValueError, f, r, n)


if __name__ == "__main__":
    unittest.main()
