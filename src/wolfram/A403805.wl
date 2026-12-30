(* ::Package:: *)

(* Size of the largest subset of {1..n} with no 3-element subset whose pairwise GCDs are all equal (Erdos problem #535), and the same with r elements in place of 3. The search is the C function a403805_list in src/c/a403805/a403805.c, called through ForeignFunctionLoad; docs/A403805.md has the one-line build and the method. *)

BeginPackage["OEIS`"];

A403805::usage = "A403805[n] gives the size of the largest subset of {1..n} having no 3-element subset {x, y, z} with gcd(x, y) = gcd(y, z) = gcd(x, z). It needs the library built from src/c/a403805.";
GCDCliqueFreeList::usage = "GCDCliqueFreeList[r, nmax] gives, for n = 1, ..., nmax, the size of the largest subset of {1..n} having no r-element subset whose pairwise GCDs are all equal. GCDCliqueFreeList[3, nmax] lists A403805.";
GCDCliqueFreeSubset::usage = "GCDCliqueFreeSubset[r, n] gives one largest subset of {1..n} having no r-element subset whose pairwise GCDs are all equal.";

Begin["`Private`"];


(* The library is looked up relative to this file, so remember where it was loaded from *)

a403805PackageDirectory = DirectoryName[$InputFileName];


(* ::Subsection:: *)
(*The C library*)


(* ::Text:: *)
(*The library is a403805.dylib (.so, .dll) in build/ at the repository root, or in the directory named by the environment variable A403805_LIB. It is loaded at the first call and kept for the session. A failed lookup is not remembered, so the library can be built without restarting the kernel; after rebuilding a library that is already loaded, restart it.*)


a403805Directory[] := With[{env = Environment["A403805_LIB"]},
  If[StringQ[env], env, FileNameJoin[{a403805PackageDirectory, "..", "..", "build"}]]]

a403805Function[] := Module[{lib, f},
  lib = FileNameJoin[{a403805Directory[], "a403805" <> Switch[$OperatingSystem, "Windows", ".dll", "MacOSX", ".dylib", _, ".so"]}];
  If[! FileExistsQ[lib], Return[$Failed, Module]];
  f = ForeignFunctionLoad[lib, "a403805_list",
    {"CInt", "CInt", "RawPointer"::["CInt"], "RawPointer"::["CInt"]} -> "CInt"];
  If[Head[f] === ForeignFunction, a403805Function[] = f, $Failed]]


(* ::Subsection:: *)
(*Calling it*)


(* ::Text:: *)
(*a403805Run[head, r, nmax] gives {{f_r(1), ..., f_r(nmax)}, subset}, with a largest subset of {1..nmax}, or $Failed after a message from head. The C function writes both into output arrays of nmax integers and returns the size of the subset, or a negative error code. Every r above nmax gives the same answer, so r is cut to nmax + 1, and nmax to 2^15, which is above the limit of any build; both then fit a C int.*)


a403805Run[head_, r_, nmax_] := Module[{f = a403805Function[], len = Min[nmax, 2^15], sizes, subset, val},
  If[f === $Failed, Message[MessageName[head, "nolib"], a403805Directory[]]; Return[$Failed, Module]];
  sizes = RawMemoryAllocate["CInt", len];
  subset = RawMemoryAllocate["CInt", len];
  val = f[Max[3, Min[r, len + 1]], len, sizes, subset];
  Which[
   val === -1, Message[MessageName[head, "range"], nmax]; $Failed,
   ! (IntegerQ[val] && val > 0), Message[MessageName[head, "cfail"], val]; $Failed,
   True, {RawMemoryImport[sizes, {"List", len}], Sort[RawMemoryImport[subset, {"List", val}]]}]]


(* ::Subsection:: *)
(*Public functions*)


a403805OrderQ[r_] := IntegerQ[r] && r >= 3

a403805PositiveQ[n_] := IntegerQ[n] && n > 0

A403805[n_?a403805PositiveQ] := With[{res = a403805Run[A403805, 3, n]},
  If[res === $Failed, $Failed, Last[First[res]]]]

GCDCliqueFreeList[r_?a403805OrderQ, nmax_?a403805PositiveQ] := With[{res = a403805Run[GCDCliqueFreeList, r, nmax]},
  If[res === $Failed, $Failed, First[res]]]

GCDCliqueFreeSubset[r_?a403805OrderQ, n_?a403805PositiveQ] := With[{res = a403805Run[GCDCliqueFreeSubset, r, n]},
  If[res === $Failed, $Failed, Last[res]]]


(* ::Subsection:: *)
(*Messages*)


Scan[
  Function[f,
    MessageName[f, "posint"] = "`1` is not a positive integer.";
    MessageName[f, "order"] = "`1` is not an integer greater than 2.";
    MessageName[f, "nolib"] = "The library built from src/c/a403805 was not found in `1`, or could not be loaded; see docs/A403805.md.";
    MessageName[f, "range"] = "`1` is above the limit of the library, 255 unless it was built with a larger WORDS.";
    MessageName[f, "cfail"] = "The C function returned `1`."],
  {A403805, GCDCliqueFreeList, GCDCliqueFreeSubset}]

A403805[n_] := (Message[A403805::posint, n]; $Failed) /; ! a403805PositiveQ[n]

GCDCliqueFreeList[r_, _] := (Message[GCDCliqueFreeList::order, r]; $Failed) /; ! a403805OrderQ[r]
GCDCliqueFreeList[r_, n_] := (Message[GCDCliqueFreeList::posint, n]; $Failed) /; a403805OrderQ[r] && ! a403805PositiveQ[n]

GCDCliqueFreeSubset[r_, _] := (Message[GCDCliqueFreeSubset::order, r]; $Failed) /; ! a403805OrderQ[r]
GCDCliqueFreeSubset[r_, n_] := (Message[GCDCliqueFreeSubset::posint, n]; $Failed) /; a403805OrderQ[r] && ! a403805PositiveQ[n]


End[];


EndPackage[];
