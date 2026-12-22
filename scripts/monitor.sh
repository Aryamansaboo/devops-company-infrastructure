#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'
ENV_FILE="${ENV_FILE:-/etc/devopsapp/app.env}"
LOG_FILE="${MONITOR_LOG:-/var/log/devopsapp/monitor.log}"
[[ -r "$ENV_FILE" ]] || { echo "Cannot read $ENV_FILE" >&2; exit 2; }
set -a; source "$ENV_FILE"; set +a
DISK_WARN_PERCENT="${DISK_WARN_PERCENT:-80}"
MEMORY_WARN_PERCENT="${MEMORY_WARN_PERCENT:-85}"
CPU_WARN_PERCENT="${CPU_WARN_PERCENT:-85}"
HEALTH_URL="${HEALTH_URL:-http://127.0.0.1:${APP_PORT:-8000}/health}"
for v in "$DISK_WARN_PERCENT" "$MEMORY_WARN_PERCENT" "$CPU_WARN_PERCENT"; do
  [[ "$v" =~ ^[0-9]+$ ]] && ((v<=100)) || { echo "Invalid threshold: $v" >&2; exit 2; }
done
mkdir -p "$(dirname "$LOG_FILE")"
read_cpu(){ read -r _ u n s i w irq sirq st _ _ </proc/stat; echo "$((i+w)) $((u+n+s+i+w+irq+sirq+st))"; }
read -r i1 t1 < <(read_cpu); sleep 1; read -r i2 t2 < <(read_cpu)
dt=$((t2-t1)); di=$((i2-i1)); cpu=0; ((dt>0)) && cpu=$(((100*(dt-di))/dt))
mt=$(awk '/^MemTotal:/{print $2}' /proc/meminfo); ma=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)
[[ "$mt" =~ ^[0-9]+$ && "$ma" =~ ^[0-9]+$ && "$mt" -gt 0 ]] || exit 2
mem=$(((100*(mt-ma))/mt))
disk=$(df -P /opt/devopsapp | awk 'NR==2{gsub(/%/,"",$5);print $5}')
[[ "$disk" =~ ^[0-9]+$ ]] || exit 2
health=ok; curl -fsS --max-time 5 "$HEALTH_URL" >/dev/null || health=failed
warnings=0
((disk<=DISK_WARN_PERCENT)) || warnings=$((warnings+1))
((mem<=MEMORY_WARN_PERCENT)) || warnings=$((warnings+1))
((cpu<=CPU_WARN_PERCENT)) || warnings=$((warnings+1))
[[ "$health" == ok ]] || warnings=$((warnings+1))
level=INFO; ((warnings==0)) || level=WARN
printf '%s level=%s disk=%s%% memory=%s%% cpu=%s%% health=%s warnings=%s\n' "$(date -u +%FT%TZ)" "$level" "$disk" "$mem" "$cpu" "$health" "$warnings" | tee -a "$LOG_FILE"
((warnings==0))
