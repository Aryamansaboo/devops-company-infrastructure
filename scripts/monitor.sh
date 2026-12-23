#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

ENV_FILE="${ENV_FILE:-/etc/devopsapp/app.env}"
# systemd supplies the environment file to this unit; direct runs can override it.
if [[ ! -r "$ENV_FILE" ]]; then
  echo "Cannot read environment file: $ENV_FILE" >&2
  exit 2
fi

# The file is a trusted, root-owned deployment configuration.
set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

LOG_FILE="${MONITOR_LOG:-/var/log/devopsapp/monitor.log}"
DISK_WARN_PERCENT="${DISK_WARN_PERCENT:-80}"
MEMORY_WARN_PERCENT="${MEMORY_WARN_PERCENT:-85}"
CPU_WARN_PERCENT="${CPU_WARN_PERCENT:-85}"
HEALTH_URL="${HEALTH_URL:-http://127.0.0.1:${APP_PORT:-8000}/health}"
CHECK_PATH="${DISK_CHECK_PATH:-/opt/devopsapp}"

for name in DISK_WARN_PERCENT MEMORY_WARN_PERCENT CPU_WARN_PERCENT; do
  value="${!name}"
  if [[ ! "$value" =~ ^[0-9]+$ ]] || (( value > 100 )); then
    echo "Invalid $name threshold: $value (expected integer 0-100)" >&2
    exit 2
  fi
done

mkdir -p "$(dirname "$LOG_FILE")"

read_cpu() {
  local user nice system idle iowait irq softirq steal
  read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
  printf '%s %s\n' "$((idle + iowait))" "$((user + nice + system + idle + iowait + irq + softirq + steal))"
}

read -r idle1 total1 < <(read_cpu)
sleep 1
read -r idle2 total2 < <(read_cpu)
total_delta=$((total2 - total1))
idle_delta=$((idle2 - idle1))
cpu=0
if (( total_delta > 0 )); then
  cpu=$((100 * (total_delta - idle_delta) / total_delta))
fi

mem_total=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
mem_available=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
if [[ ! "$mem_total" =~ ^[0-9]+$ || ! "$mem_available" =~ ^[0-9]+$ ]] || (( mem_total == 0 )); then
  echo "Unable to read memory metrics from /proc/meminfo" >&2
  exit 2
fi
memory=$((100 * (mem_total - mem_available) / mem_total))

disk=$(df -P "$CHECK_PATH" | awk 'NR==2 {gsub(/%/, "", $5); print $5}')
if [[ ! "$disk" =~ ^[0-9]+$ ]]; then
  echo "Unable to read disk usage for $CHECK_PATH" >&2
  exit 2
fi

health=ok
if ! curl --silent --show-error --fail --max-time 5 "$HEALTH_URL" >/dev/null 2>&1; then
  health=failed
fi

warnings=0
(( disk <= DISK_WARN_PERCENT )) || warnings=$((warnings + 1))
(( memory <= MEMORY_WARN_PERCENT )) || warnings=$((warnings + 1))
(( cpu <= CPU_WARN_PERCENT )) || warnings=$((warnings + 1))
[[ "$health" == ok ]] || warnings=$((warnings + 1))
level=INFO
(( warnings == 0 )) || level=WARN

printf '%s level=%s disk=%s%% memory=%s%% cpu=%s%% health=%s warnings=%s\n' \
  "$(date -u +%FT%TZ)" "$level" "$disk" "$memory" "$cpu" "$health" "$warnings" |
  tee -a "$LOG_FILE"

if (( warnings > 0 )); then
  exit 1
fi
