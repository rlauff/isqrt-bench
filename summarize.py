#!/usr/bin/env python3
"""summarize.py DIR: median ns/iter per variant and speedup over base (>1 is faster)."""
import collections, pathlib, re, statistics, sys

LINE = re.compile(r"^test (?:\S+::)?(\S+)\s+\.\.\. bench:\s+([\d,.]+) ns/iter")
T = collections.defaultdict(lambda: collections.defaultdict(list))
for f in pathlib.Path(sys.argv[1]).glob("*-*.txt"):
    for line in f.read_text().splitlines():
        if m := LINE.match(line):
            T[m[1]][f.stem.split("-")[1]].append(float(m[2].replace(",", "")))
med = statistics.median
V = ["hwdiv", "twostep", "onestep", "again"]
print("| Benchmark | base ns | #167430 | two-step | one-step | one-step ns | one- vs two-step | noise |")
print("|---|---:|---:|---:|---:|---:|---:|---:|")
for b in sorted(T, key=lambda b: (int(re.match(r"u(\d+)", b)[1]), b)):
    m = {v: med(x) for v, x in T[b].items()}
    s = {v: f"{m['base'] / m[v]:.2f}x" for v in V}
    print(f"| `{b}` | {m['base']:,.1f} | {s['hwdiv']} | {s['twostep']} | {s['onestep']} | "
          f"{m['onestep']:,.1f} | {m['twostep'] / m['onestep']:.2f}x | {s['again']} |")
