#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

build_dir=${1:-build/coverage}
results=results/coverage
verilator=${APB_VERILATOR:-verilator}
coverage_tool=${APB_VERILATOR_COVERAGE:-verilator_coverage}
python=${APB_COVERAGE_PYTHON:-python3}

mkdir -p "$build_dir" "$results"
compiler_options=()
if [[ -n ${APB_COVERAGE_CFLAGS:-} ]]; then
    compiler_options+=(-CFLAGS "$APB_COVERAGE_CFLAGS")
fi

"$verilator" --version | tee "$results/tool_version.txt"
"$verilator" --binary --timing --coverage --top-module tb_lab2 \
    --Mdir "$build_dir" -j 4 "${compiler_options[@]}" \
    rtl/apb_master.sv rtl/apb_slave.sv rtl/apb_lab_top.sv \
    sim/apb_master_wait_test.sv sim/tb_lab2.sv \
    2>&1 | tee "$results/build.log"

model="$build_dir/Vtb_lab2"
if [[ -f $model.exe ]]; then
    model=$model.exe
fi

"$model" "+verilator+coverage+file+$results/baseline.dat" +baseline_only \
    | tee "$results/baseline.log"
"$model" "+verilator+coverage+file+$results/extended.dat" \
    | tee "$results/extended.log"
grep -q -F 'PASS: ' "$results/baseline.log"
grep -q -F 'PASS: ' "$results/extended.log"

for profile in baseline extended; do
    "$coverage_tool" --write-info "$results/$profile.info" "$results/$profile.dat"
done
"$python" sim/coverage_summary.py "$results/baseline.dat" "$results/extended.dat" \
    | tee "$results/summary.txt"
