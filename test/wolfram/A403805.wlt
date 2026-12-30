(* Tests for src/wolfram/A403805.wl. They need the library built from src/c/a403805 (docs/A403805.md); without it, every
   case that computes something fails with ::nolib. *)

VerificationTest[
  Get[FileNameJoin[{DirectoryName[$TestFileName], "..", "..", "src", "wolfram", "A403805.wl"}]];
  True,
  True,
  TestID -> "load-package"
]

(* Only the three functions with a usage message are public *)

VerificationTest[
  NameQ /@ {"OEIS`A403805", "OEIS`GCDCliqueFreeList", "OEIS`GCDCliqueFreeSubset", "OEIS`a403805Run",
    "OEIS`a403805Function", "OEIS`n", "OEIS`r", "OEIS`nmax", "OEIS`f", "OEIS`head", "OEIS`Private`a403805Run"},
  {True, True, True, False, False, False, False, False, False, False, True},
  TestID -> "public-names"
]


(* Examples from docs/A403805.md *)

VerificationTest[A403805[25], 7, TestID -> "example-a25"]

VerificationTest[
  GCDCliqueFreeList[3, 20],
  {1, 2, 2, 3, 3, 3, 3, 4, 5, 5, 5, 5, 5, 5, 5, 6, 6, 7, 7, 7},
  TestID -> "example-list-20"
]

VerificationTest[
  GCDCliqueFreeList[4, 20],
  {1, 2, 3, 4, 4, 5, 5, 6, 7, 7, 7, 8, 8, 8, 8, 9, 9, 10, 10, 10},
  TestID -> "example-four-20"
]

VerificationTest[GCDCliqueFreeSubset[3, 9], {2, 3, 4, 8, 9}, TestID -> "example-subset-9"]


(* The OEIS DATA section, n = 1..80 *)

VerificationTest[
  GCDCliqueFreeList[3, 80],
  {
    1, 2, 2, 3, 3, 3, 3, 4, 5, 5, 5, 5, 5, 5, 5, 6, 6, 7, 7, 7, 7, 7, 7, 7, 7, 7, 8, 8, 8, 8, 8, 9, 9, 9, 9, 9,
    9, 9, 9, 9, 9, 9, 9, 9, 10, 10, 10, 10, 11, 11, 11, 11, 11, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12,
    12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 13},
  TestID -> "oeis-data-80"
]


(* The definition, over all subsets of {1..n} *)

VerificationTest[
  Table[
    GCDCliqueFreeList[r, 10] ===
      Table[Max[Length /@ Select[Subsets[Range[n]],
        NoneTrue[Subsets[#, {r}], Length[Union[GCD @@@ Subsets[#, {2}]]] == 1 &] &]], {n, 10}],
    {r, 3, 5}],
  {True, True, True},
  TestID -> "definition-10"
]


(* The subsets are valid and have the listed size *)

VerificationTest[
  Function[{r, n},
    Module[{s = GCDCliqueFreeSubset[r, n]},
      {Length[s] == Last[GCDCliqueFreeList[r, n]], SubsetQ[Range[n], s],
       NoneTrue[Subsets[s, {r}], Length[Union[GCD @@@ Subsets[#, {2}]]] == 1 &]}]] @@@ {{3, 40}, {4, 25}, {5, 15}},
  {{True, True, True}, {True, True, True}, {True, True, True}},
  TestID -> "subsets-valid"
]


(* The C code keeps its tables in static arrays: a call must not see those of an earlier one *)

VerificationTest[
  {GCDCliqueFreeList[4, 30], GCDCliqueFreeList[3, 20], GCDCliqueFreeList[4, 20]}[[All, ;; 20]],
  {{1, 2, 3, 4, 4, 5, 5, 6, 7, 7, 7, 8, 8, 8, 8, 9, 9, 10, 10, 10},
   {1, 2, 2, 3, 3, 3, 3, 4, 5, 5, 5, 5, 5, 5, 5, 6, 6, 7, 7, 7},
   {1, 2, 3, 4, 4, 5, 5, 6, 7, 7, 7, 8, 8, 8, 8, 9, 9, 10, 10, 10}},
  TestID -> "repeated-calls"
]

(* With r above n nothing is forbidden, even for an r that does not fit a C int *)

VerificationTest[GCDCliqueFreeList[2^40, 5], {1, 2, 3, 4, 5}, TestID -> "large-order"]


(* No library, and an n above its limit *)

VerificationTest[
  Block[{OEIS`Private`a403805Function = ($Failed &)}, A403805[5]],
  $Failed,
  {A403805::nolib},
  TestID -> "message-nolib"
]

VerificationTest[A403805[10^12], $Failed, {A403805::range}, TestID -> "message-range"]


(* Invalid arguments *)

VerificationTest[A403805[0], $Failed, {A403805::posint}, TestID -> "message-posint"]
VerificationTest[GCDCliqueFreeList[2, 5], $Failed, {GCDCliqueFreeList::order}, TestID -> "message-list-order"]
VerificationTest[GCDCliqueFreeList[3, 2.5], $Failed, {GCDCliqueFreeList::posint}, TestID -> "message-list-posint"]
VerificationTest[GCDCliqueFreeSubset[2, 5], $Failed, {GCDCliqueFreeSubset::order}, TestID -> "message-subset-order"]
VerificationTest[GCDCliqueFreeSubset[3, -1], $Failed, {GCDCliqueFreeSubset::posint}, TestID -> "message-subset-posint"]
