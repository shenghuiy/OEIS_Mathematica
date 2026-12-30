"""A403805 (Erdos problem #535): the size of the largest subset of {1..n} with no three elements whose pairwise
GCDs are all equal, and the same with r elements in place of three. The method is described in docs/A403805.md;
src/c/a403805/a403805.c runs the same search, faster.

    python a403805.py 100      # a(1), ..., a(100)
    python a403805.py 40 4     # the same with four elements in place of three
"""

import sys
from math import gcd


def _search(r, nmax):
    """Yield (size, subset) for n = 1..nmax, where subset (largest element first) is optimal in {1..n}."""
    size = [0]
    nbr = [{}]  # nbr[x][g] has bit y set for each y < x with gcd(x, y) = g
    best = ()

    def forbidden(mask, members, g, k):
        # The bits of mask that complete a clique of gcd g with some k of the members (themselves such a clique)
        if k == 0:
            return mask
        out = 0
        for i, y in enumerate(members):
            rest = mask & nbr[y][g]
            if rest:
                later = [w for w in members[i + 1:] if gcd(w, y) == g] if k > 1 else []
                out |= forbidden(rest, later, g, k - 1)
        return out

    def add(chosen, cand, z):
        # The candidates left after choosing z, which is below every chosen element and above every candidate
        groups = {}
        for y in chosen:
            groups.setdefault(gcd(y, z), []).append(y)
        for g, members in groups.items():
            if g in nbr[z]:
                cand &= ~forbidden(nbr[z][g], members, g, r - 2)
        return cand

    def extend(chosen, cand, need):
        # chosen with need more elements of cand, or None
        if need == 0:
            return chosen
        while bin(cand).count("1") >= need:
            z = cand.bit_length() - 1
            if size[z] < need:  # what is left lies in {1..z}
                return None
            cand ^= 1 << z
            found = extend(chosen + (z,), add(chosen, cand, z), need - 1)
            if found:
                return found
        return None

    for n in range(1, nmax + 1):
        row = {}
        for y in range(1, n):
            g = gcd(n, y)
            row[g] = row.get(g, 0) | 1 << y
        nbr.append(row)
        # the size grows by at most 1, and only through a subset that contains n
        best = extend((n,), (1 << n) - 2, size[-1]) or best
        size.append(len(best))
        yield size[-1], best


def _check(r, n):
    if not (isinstance(r, int) and r >= 3):
        raise ValueError("r must be an integer >= 3")
    if not (isinstance(n, int) and n >= 1):
        raise ValueError("n must be a positive integer")


def gcd_clique_free_list(r, nmax):
    """For n = 1..nmax, the largest size of a subset of {1..n} with no r elements having equal pairwise GCDs."""
    _check(r, nmax)
    return [s for s, _ in _search(r, nmax)]


def gcd_clique_free_subset(r, n):
    """One such subset of the largest size for this n, sorted."""
    _check(r, n)
    for _, best in _search(r, n):
        pass
    return sorted(best)


def a403805(n):
    """A403805(n)."""
    return gcd_clique_free_list(3, n)[-1]


if __name__ == "__main__":
    print(*gcd_clique_free_list(int(sys.argv[2]) if len(sys.argv) > 2 else 3, int(sys.argv[1])), sep=", ")
