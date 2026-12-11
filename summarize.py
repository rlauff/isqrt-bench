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
print("| Benchmark | base ns | #167430 ns | #167435 ns | #167430 | #167435 | noise (base2) |")
print("|---|---:|---:|---:|---:|---:|---:|")
key = lambda b: (int(re.match(r"u(\d+)", b)[1]), b)
for b in sorted(T, key=key):
    m = {v: med(x) for v, x in T[b].items()}
    print(f"| `{b}` | {m['base']:,.1f} | {m['hwdiv']:,.1f} | {m['newton']:,.1f} | "
          f"{m['base'] / m['hwdiv']:.2f}x | {m['base'] / m['newton']:.2f}x | {m['base'] / m['base2']:.2f}x |")
