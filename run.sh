#!/usr/bin/env bash
# run.sh [rounds]: benchmark four versions of core's int_sqrt.rs, each built into std with -Zbuild-std.
#   base    = upstream before both PRs, hwdiv = rust-lang/rust#167430
#   twostep = rust-lang/rust#167435 as first pushed, onestep = variants/onestep.rs (one Newton step for u64)
# Runs are interleaved; "again" is the base binary a second time and shows the noise.
# Env: TOOLCHAIN (nightly), FILTER (bench name filter).
set -euo pipefail
cd "$(dirname "$0")"
ROUNDS=${1:-10}; TOOLCHAIN=${TOOLCHAIN:-nightly-2026-12-10}; FILTER=${FILTER:-}
BASE=26ea3e3a208cb505e3e070165ac6ce744dbd37b5
HWDIV=dd2faa157e92a04f403c3cf9ad27b19d646c6af7
TWOSTEP=fda0a097a39b81c280f0ab0bd286f10d62e2ad32
F=library/core/src/num/imp/int_sqrt.rs
HOST=$(rustc "+$TOOLCHAIN" -vV | sed -n 's/^host: //p')
STD=$(rustc "+$TOOLCHAIN" --print sysroot)/lib/rustlib/src/rust/$F
mkdir -p src-int_sqrt bin results
for v in base:$BASE hwdiv:$HWDIV twostep:$TWOSTEP; do
  curl -sSfL --retry 3 "https://raw.githubusercontent.com/rust-lang/rust/${v#*:}/$F" -o "src-int_sqrt/${v%%:*}.rs"
done
cp variants/onestep.rs src-int_sqrt/onestep.rs
cp "$STD" src-int_sqrt/original.rs; trap 'cp src-int_sqrt/original.rs "$STD"' EXIT
cmp -s src-int_sqrt/base.rs "$STD" || { echo "error: $TOOLCHAIN does not contain the expected base int_sqrt.rs"; exit 1; }
for v in base hwdiv twostep onestep; do
  cp "src-int_sqrt/$v.rs" "$STD"
  B="cargo +$TOOLCHAIN -Zbuild-std=std,panic_unwind,test"
  echo "== building $v"
  $B run -q --release --target "$HOST" --target-dir "target-$v"
  exe=$($B bench --no-run --bench isqrt --target "$HOST" --target-dir "target-$v" --message-format=json 2>/dev/null |
    python3 -c 'import json,sys
for l in sys.stdin:
    d = json.loads(l) if l.startswith("{") else {}
    if d.get("executable") and d["target"]["name"] == "isqrt": print(d["executable"])' | tail -1)
  cp "$exe" "bin/$v"
done
rm -f results/*.txt
for i in $(seq 1 "$ROUNDS"); do
  for v in base hwdiv twostep onestep again; do
    b=$v; [ "$v" = again ] && b=base
    "bin/$b" --bench $FILTER > "results/$i-$v.txt"
  done
  echo "round $i/$ROUNDS done"
done
{ rustc "+$TOOLCHAIN" -V; uname -sm; (lscpu 2>/dev/null | grep -E 'Model name|Vendor|^CPU\(s\)') || sysctl -n machdep.cpu.brand_string; } | tee results/machine.info
python3 summarize.py results | tee results/summary.md
