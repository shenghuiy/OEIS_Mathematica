/* A403805 (Erdos problem #535) and its r-element versions: for n = 1..nmax, the size of the largest subset of {1..n}
   with no r elements whose pairwise GCDs are all equal. The same search as src/python/a403805.py,
   for longer runs; the method is described in docs/A403805.md.

   cc -O3 -march=native -o a403805 a403805.c        (GCC or Clang)
   ./a403805 nmax [r]                               (r = 3 by default; prints "n a(n)" lines, as in a b-file)

   The same file built as a shared library in build/ serves src/wolfram/A403805.wl (.so on Linux; from the repository root):
   mkdir -p build && cc -O3 -shared -fPIC -o build/a403805.dylib src/c/a403805/a403805.c */

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

/* 64-bit words per mask, so n <= 64 * WORDS - 1; raise with -DWORDS=8 for larger n */
#ifndef WORDS
#define WORDS 4
#endif
#define MAXN (64 * WORDS - 1)

#ifdef _WIN32
#define EXPORT __declspec(dllexport)
#else
#define EXPORT
#endif

typedef struct { uint64_t w[WORDS]; } Bits;

static int r = 3;
static int size[MAXN + 1];
static uint16_t gcds[MAXN + 1][MAXN + 1];
static Bits *nbr[MAXN + 1];  /* nbr[x][g] has bit y set for each y < x with gcd(x, y) = g */

static int gcd(int a, int b) { while (b) { int t = a % b; a = b; b = t; } return a; }

static int count(const Bits *b)
{
   int s = 0;
   for (int i = 0; i < WORDS; ++i) s += __builtin_popcountll(b->w[i]);
   return s;
}

static int top(const Bits *b)
{
   for (int i = WORDS - 1; i >= 0; --i)
      if (b->w[i]) return 64 * i + 63 - __builtin_clzll(b->w[i]);
   return 0;
}

/* Remove from cand the bits of mask that complete a clique of gcd g with some k of the members (themselves such a clique) */
static void forbid(Bits *cand, const Bits *mask, const int *members, int len, int g, int k)
{
   if (k == 0)
   {
      for (int i = 0; i < WORDS; ++i) cand->w[i] &= ~mask->w[i];
      return;
   }
   for (int i = 0; i < len; ++i)
   {
      int y = members[i], later[MAXN + 1], m = 0;
      Bits rest;
      for (int j = 0; j < WORDS; ++j) rest.w[j] = mask->w[j] & nbr[y][g].w[j];
      if (k > 1)
         for (int j = i + 1; j < len; ++j)
            if (gcds[members[j]][y] == g) later[m++] = members[j];
      forbid(cand, &rest, later, m, g, k - 1);
   }
}

/* 1 if need more elements can be added to chosen from cand, else 0 */
static int extend(int *chosen, int len, Bits cand, int need)
{
   if (need == 0) return 1;
   while (count(&cand) >= need)
   {
      int z = top(&cand);
      if (size[z] < need) return 0;  /* what is left lies in {1..z} */
      cand.w[z >> 6] &= ~(UINT64_C(1) << (z & 63));
      Bits next = cand;
      if (r == 3)
         for (int i = 0; i < len; ++i)
         {
            int g = gcds[chosen[i]][z];
            const Bits *a = &nbr[z][g], *b = &nbr[chosen[i]][g];
            for (int j = 0; j < WORDS; ++j) next.w[j] &= ~(a->w[j] & b->w[j]);
         }
      else for (int i = 0; i < len; ++i)
      {
         /* the group of gcd g is handled at its first member */
         int g = gcds[chosen[i]][z], members[MAXN + 1], m = 0, first = 1;
         for (int j = 0; j < i && first; ++j) first = gcds[chosen[j]][z] != g;
         if (!first) continue;
         for (int j = i; j < len; ++j)
            if (gcds[chosen[j]][z] == g) members[m++] = chosen[j];
         forbid(&next, &nbr[z][g], members, m, g, r - 2);
      }
      chosen[len] = z;
      if (extend(chosen, len + 1, next, need - 1)) return 1;
   }
   return 0;
}

/* One term: builds the masks of n, then sets size[n]. Terms 1..n-1 must be done. Returns 1 if size[n] is a new record,
   when chosen[0..size[n]-1] is a subset of that size, 0 if it is not, and -1 when out of memory. */
static int step(int n, int *chosen)
{
   Bits cand = {{0}};
   int found;
   nbr[n] = calloc((size_t) n + 1, sizeof(Bits));
   if (!nbr[n]) return -1;
   for (int y = 1; y < n; ++y)
   {
      int g = gcd(n, y);
      gcds[n][y] = gcds[y][n] = (uint16_t) g;
      nbr[n][g].w[y >> 6] |= UINT64_C(1) << (y & 63);
      cand.w[y >> 6] |= UINT64_C(1) << (y & 63);
   }
   chosen[0] = n;
   /* the size grows by at most 1, and only through a subset that contains n */
   found = extend(chosen, 1, cand, size[n - 1]);
   size[n] = size[n - 1] + found;
   return found;
}

/* The library entry point, called by src/wolfram/A403805.wl. Writes the terms for n = 1..nmax to sizes[0..nmax-1] and
   an optimal subset of {1..nmax}, largest element first, to subset, which must have room for nmax numbers.
   Returns the size of that subset, or -1 for order < 3 or nmax outside 1..MAXN, or -2 when out of memory.
   It works in static arrays, so only one call may run at a time. */
EXPORT int a403805_list(int order, int nmax, int *sizes, int *subset)
{
   int chosen[MAXN + 1], result = 0;
   if (order < 3 || nmax < 1 || nmax > MAXN) return -1;
   r = order;
   for (int n = 1; n <= nmax; ++n)
   {
      int found = step(n, chosen);
      if (found < 0) { result = -2; break; }
      if (found)
         for (int i = 0; i < size[n]; ++i) subset[i] = chosen[i];
      sizes[n - 1] = size[n];
      result = size[n];
   }
   for (int n = 1; n <= nmax; ++n) { free(nbr[n]); nbr[n] = NULL; }
   return result;
}

int main(int argc, char **argv)
{
   int nmax = argc > 1 ? atoi(argv[1]) : 0, chosen[MAXN + 1];
   if (argc > 2) r = atoi(argv[2]);
   if (nmax < 1 || nmax > MAXN || r < 3)
   {
      fprintf(stderr, "usage: a403805 nmax [r], with 1 <= nmax <= %d and r >= 3\n", MAXN);
      return 1;
   }
   for (int n = 1; n <= nmax; ++n)
   {
      if (step(n, chosen) < 0) { fprintf(stderr, "out of memory\n"); return 1; }
      printf("%d %d\n", n, size[n]);
      fflush(stdout);
   }
   return 0;
}
