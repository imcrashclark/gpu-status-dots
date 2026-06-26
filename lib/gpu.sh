# shellcheck shell=bash
# Shared sysfs readers and threshold helpers.

gpu_config_value() {
  local file=$1
  local wanted=$2
  [ -r "$file" ] || return 1
  awk -v wanted="$wanted" '
    /^[[:space:]]*#/ { next }
    index($0, ":") == 0 { next }
    {
      split($0, parts, ":")
      name = parts[1]
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
      if (name != wanted) next
      value = substr($0, index($0, ":") + 1)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", value)
      print value
      exit
    }
  ' "$file"
}

gpu_read_int() {
  local path=$1
  local raw
  [ -r "$path" ] || return 1
  raw=$(tr -d '[:space:]' < "$path") || return 1
  case "$raw" in
    ''|*[!0-9]*) return 1 ;;
  esac
  printf '%s\n' "$raw"
}

gpu_first_temp_file() {
  local card=$1
  local candidate
  for candidate in "$card"/device/hwmon/hwmon*/temp1_input; do
    if [ -r "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

gpu_memory_mb() {
  local card=$1
  local bytes
  if ! bytes=$(gpu_read_int "$card/device/mem_info_vram_total"); then
    printf 'na\n'
    return 1
  fi
  printf '%s\n' "$((bytes / 1048576))"
}

gpu_temp_c() {
  local card=$1
  local file
  local millideg
  if ! file=$(gpu_first_temp_file "$card"); then
    printf 'na\n'
    return 1
  fi
  if ! millideg=$(gpu_read_int "$file"); then
    printf 'na\n'
    return 1
  fi
  printf '%s\n' "$((millideg / 1000))"
}

gpu_threshold_state() {
  local memory_mb=$1
  local temp_c=$2
  local memory_limit=$3
  local temp_limit=$4
  local state=ok
  if [ "$memory_mb" != "na" ] && [ "$memory_mb" -ge "$memory_limit" ]; then
    state=memory
  fi
  if [ "$temp_c" != "na" ] && [ "$temp_c" -ge "$temp_limit" ]; then
    if [ "$state" = "ok" ]; then
      state=temperature
    else
      state=memory+temperature
    fi
  fi
  printf '%s\n' "$state"
}

gpu_list_cards() {
  local root=$1
  local card
  for card in "$root"/card[0-9]*; do
    if [ -d "$card" ]; then
      printf '%s\n' "$card"
    fi
  done
}

gpu_positive_int() {
  case "$1" in
    ''|*[!0-9]*) return 1 ;;
  esac
  [ "$1" -gt 0 ]
}
