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

config_value=$(gpu_config_value "$root/config/gpu-status.yml" memory_threshold_mb)
[ "$config_value" = "4096" ]

make_card card0 2147483648 45000
make_card card1 5368709120 86000
mkdir -p "$tmp/card2/device"
printf '%s\n' 1048576 > "$tmp/card2/device/mem_info_vram_total"

text=$("$root/bin/gpu-status" --device-root "$tmp" --memory-threshold-mb 4096 --temperature-threshold-c 80)
grep -q 'card0 memory_mb=2048 temp_c=45 status=ok' <<< "$text"
grep -q 'card1 memory_mb=5120 temp_c=86 status=memory+temperature' <<< "$text"
grep -q 'card2 memory_mb=1 temp_c=na status=ok' <<< "$text"

set +e
"$root/bin/gpu-status" --device-root "$tmp" --memory-threshold-mb 4096 --temperature-threshold-c 80 --fail-on-threshold >/dev/null
status=$?
set -e
[ "$status" -eq 1 ]

printf 'all checks passed\n'
