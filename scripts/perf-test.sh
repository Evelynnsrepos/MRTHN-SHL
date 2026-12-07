#!/usr/bin/env bash
# Phase-0 performance gate. Run inside your real niri session:
#   mrthn-shl perf-test            (30 s idle, 60 s animating, 30 s idle)
# Uses an already running mrthn-shl; otherwise starts one and stops it again when done.
# Budget (docs/PLAN.md, section 6): < 400 MB RSS total, ~0 % GPU when idle, no dropped frames.
set -euo pipefail
IDLE=${IDLE:-30}; ANIM=${ANIM:-60}; BUDGET_MB=${BUDGET_MB:-400}
dir="${MRTHN_SHELL_DIR:-$(cd "$(dirname "$0")/../shell" && pwd)}"
ipc() { quickshell ipc -p "$dir" call mrthn "$@"; }

pid_of() { ipc status 2>/dev/null | sed -n 's/.*"pid":\([0-9]*\).*/\1/p'; }
pid=$(pid_of || true)
if [[ -z "$pid" ]]; then
  quickshell --no-duplicate -p "$dir" >/dev/null 2>&1 &
  own=$!
  trap 'kill "$own" 2>/dev/null; wait "$own" 2>/dev/null' EXIT INT TERM
  for _ in {1..20}; do sleep 0.5; pid=$(pid_of || true); [[ -n "$pid" ]] && break; done
  [[ -n "$pid" ]] || { echo "mrthn-shl did not start" >&2; exit 1; }
  echo "started mrthn-shl for this test; it stops again when the test ends"
fi

gpu_file=$(ls /sys/class/drm/card*/device/gpu_busy_percent 2>/dev/null | head -1 || true)
clk=$(getconf CLK_TCK)

# sample <seconds> <label>: prints "label max_rss_mb avg_cpu_pct avg_gpu_pct"
sample() {
  local secs=$1 label=$2 max=0 gsum=0 n=0
  local t0 t1; t0=$(awk '{print $14+$15}' /proc/$pid/stat)
  for ((i = 0; i < secs; i++)); do
    rss=$(awk '/VmRSS/{print int($2/1024)}' /proc/$pid/status)
    (( rss > max )) && max=$rss
    if [[ -n "$gpu_file" ]]; then gsum=$((gsum + $(cat "$gpu_file"))); fi
    n=$((n + 1)); sleep 1
  done
  t1=$(awk '{print $14+$15}' /proc/$pid/stat)
  local cpu; cpu=$(awk -v a="$t0" -v b="$t1" -v s="$secs" -v c="$clk" 'BEGIN{printf "%.1f", (b-a)/c/s*100}')
  local gpu="n/a"; [[ -n "$gpu_file" ]] && gpu=$((gsum / n))
  echo "$label $max $cpu $gpu"
}

echo "pid $pid  gpu counter: ${gpu_file:-none (GPU % not measured)}"
echo "phase      rss_mb cpu_% gpu_%"
r1=$(sample "$IDLE" idle-before); echo "$r1"
ipc perf start >/dev/null
r2=$(sample "$ANIM" animating); echo "$r2"
report=$(ipc perfReport)
ipc perf stop >/dev/null
r3=$(sample "$IDLE" idle-after); echo "$r3"
echo "frames: $report"

max_rss=$(printf '%s\n%s\n%s\n' "$r1" "$r2" "$r3" | awk '{if($2>m)m=$2} END{print m}')
dropped=$(sed -n 's/.*"dropped":\([0-9]*\).*/\1/p' <<<"$report")
fail=0
(( max_rss < BUDGET_MB )) || { echo "FAIL: RSS ${max_rss} MB >= ${BUDGET_MB} MB"; fail=1; }
(( ${dropped:-0} == 0 )) || { echo "FAIL: ${dropped} dropped frames while animating"; fail=1; }
idle_gpu=$(awk '{print $4}' <<<"$r3")
if [[ "$idle_gpu" != n/a ]] && (( idle_gpu > 3 )); then echo "WARN: GPU ${idle_gpu}% after animations stopped (other apps count too)"; fi
(( fail == 0 )) && echo "PASS: within budget"
exit $fail
