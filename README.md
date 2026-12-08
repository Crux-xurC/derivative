# derivative

Lowers the regions of C code that no calc row passed to C ABI functions, with LLVM's code extractor, so each can be given rows of its own.
It is one of the tools before [Chicomecoatl](https://github.com/Crux-xurC/chicomecoatl): Chicomecoatl's `come seeding` asks it for the
regions left uncovered (its record R37), and reads back what it made of each.

## Use

```
nix develop
dune exec -- derivative <project root> <requests.jsonl> --out DIR [--work DIR]
dune exec -- derivative <project root> --from-manuscript <manuscript.jsonl> --out DIR [--work DIR]
```

A request is one region, as manuscript's `--llvm` output names it; `come seeding` writes them to `<field>/requests.jsonl`:

```json
{"region":"src/t.c#168","source":"src/t.c","function":"acc","start":[11,31],"end":[16,4],"body_hash":"…"}
```

`--from-manuscript` asks for every region no row of a manuscript `--llvm` output passed, with no `body_hash` (for trying derivative without
Chicomecoatl; seeding counts only rows that ended well, and does not ask again for a region already lowered or stopped).

For each C file with regions to lower:

1. The file is compiled to LLVM IR as Xipe Totec's C adapter builds it — UBSan's checks and LLVM's coverage in it, `-fno-wrapv`, the
   project's `compile_flags.txt` — with `-O0` but without `optnone` and with the values' names kept, and `opt -passes=mem2reg` is run, so a
   region's inputs are values, not memory
2. A region becomes the blocks whose debug locations all lie in it (UBSan's check blocks too), with the blocks without a location whose
   predecessors are all in it. A region containing the function's first block is the **whole function**: the function itself. A region
   whose blocks lie in another region asked for is **within** it. A region entered at more than one block, or with no instructions, is not
   lowered
3. `opt -passes=extract-blocks` turns each region into a function, in place: the whole module is kept, so LLVM's coverage counters and
   UBSan's handlers stay where they are. The new functions are made visible and named after the region (`xt_<function>_<line>_<column>`).
   The values that leave the region are outputs (pointers); a region with several exits returns which one it took

The output directory is a project of its own for Xipe Totec (language `llvm_ir`): `src/t.ll` for `src/t.c`, and `lowered.jsonl`, one line
per region:

```json
{"region":"src/two.c#60", …, "layer":"llvm_ir","state":"lowered","module":"src/two","lowered_as":"xt_two_3_14",
 "signature":"bool (int, int, int *, int *)","params":["a","b","",""],"outputs":[2,3],
 "exits":[{"value":1,"to":"return","at":[10,1]},{"value":0,"to":"if.end4","at":[9,12]}],"whole_function":false}
```

| `state` | Meaning |
|---|---|
| `lowered` with `lowered_as` | the region is the function `lowered_as` (`whole_function`: the original function itself) |
| `lowered` with `within` | the region's blocks are in the function of the region `within` |
| `stopped` | not lowered: `stop_reason` `unextractable`, `detail` why |

- `signature` is a C spelling for embody's C seam: the IR keeps no signedness, so an `i32` is `int` and an `i64` `int64_t`; `i1` is
  `bool`. `outputs` are the positions of the outputs (each `<type> *`), `params` the names the source gave the values (`""` where none)
- `exits`: which value of the return leads where in the original function (the block and its first line and column)
- A line is keyed by (`region`, `body_hash`, `layer`): asked again, a region is not lowered again; asked with another `body_hash`, its line
  is replaced. The `.ll` files are rebuilt from every line each run, the same way

**Needs**: clang and opt of the LLVM that Xipe Totec's C adapter uses (the flake's, the same pin), LLVM's OCaml bindings.

## Tests

```
dune test
```

Over `test/fixture/` (clang and opt from the dev shell): the requests from manuscript's output, a region with one output, the whole
function, regions within another, a region with two exits and two outputs, a function that is not there, and asking again.
