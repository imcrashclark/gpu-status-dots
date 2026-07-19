#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# shellcheck source=../lib/gpu.sh
. "$root/lib/gpu.sh"

make_card() {
  local name=$1
  local memory=$2
  local temp=$3
  mkdir -p "$tmp/$name/device/hwmon/hwmon0"
  printf '%s\n' "$memory" > "$tmp/$name/device/mem_info_vram_total"
  printf '%s\n' "$temp" > "$tmp/$name/device/hwmon/hwmon0/temp1_input"
}

make_card card0 2147483648 45000
make_card card1 5368709120 86000

text=$("$root/bin/gpu-status" --device-root "$tmp" --memory-threshold-mb 4096 --temperature-threshold-c 80)
grep -q 'card0 memory_mb=2048 temp_c=45 status=ok' <<< "$text"
grep -q 'card1 memory_mb=5120 temp_c=86 status=memory+temperature' <<< "$text"

printf 'all checks passed\n'
