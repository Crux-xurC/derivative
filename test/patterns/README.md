# Patterns (Chicomecoatl's A'5-1)

derivative alone, over small C patterns: `proj/src/pNN.c` (one pattern each), `drive/drive.c` (the "rows": inputs that leave
some regions unpassed), `requests.jsonl` (the regions no input passed, made once from llvm-cov's export by
`tools/requests.py` and kept fixed; the two ids of p23, one point in two functions, then given `@<function>` by hand, as
seeding does), `lowered.out` (derivative's record of them, 2026-12-09), `check/check.c` (calls the lowered
functions and prints their values beside the expected ones). `comb/` is the same for six combinations of patterns.

    clang -O0 -g -fprofile-instr-generate -fcoverage-mapping -o run proj/src/*.c drive/drive.c
    LLVM_PROFILE_FILE=r.profraw ./run && llvm-profdata merge -o r.profdata r.profraw
    llvm-cov export -instr-profile r.profdata run | python3 -I tools/requests.py "$PWD/proj" > requests.jsonl
    derivative proj requests.jsonl --out low --work w
    clang -g -fsanitize=undefined -fprofile-instr-generate -Wno-override-module -o chk low/src/*.ll check/check.c && ./chk

The results, the gaps from what was expected and whether each gap can be solved are Chicomecoatl's notes (not here).
