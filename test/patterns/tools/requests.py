# llvm-cov export (stdin) -> requests.jsonl: code regions (kind 0) with count 0 in the project's src files
import json, sys
root = sys.argv[1].rstrip("/") + "/"
def offset(text, line, col):
    lines = text.split("\n")
    return sum(len(l) + 1 for l in lines[: line - 1]) + col - 1
out = []
for f in json.load(sys.stdin)["data"][0]["functions"]:
    name = f["name"].split(":")[-1]
    for r in f["regions"]:
        ls, cs, le, ce, count, fid, _exp, kind = r[:8]
        path = f["filenames"][fid]
        if kind != 0 or count != 0 or not path.startswith(root):
            continue
        src = path[len(root):]
        text = open(path, encoding="utf-8").read()
        out.append({"region": f"{src}#{offset(text, ls, cs)}", "source": src, "function": name,
                    "start": [ls, cs], "end": [le, ce], "body_hash": "h"})
seen = set()
for r in sorted(out, key=lambda r: (r["source"], r["start"])):
    k = (r["region"], r["function"])
    if k not in seen:
        seen.add(k); print(json.dumps(r))
