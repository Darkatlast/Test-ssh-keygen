#!/usr/bin/env bash
# health_check.sh - simple system health check
# Usage: ./health_check.sh [disk_limit%] [mem_limit%]
# Simple Change
DISK_LIMIT="${1:-80}"
MEM_LIMIT="${2:-80}"
SERVICES=("ssh" "nginx")
LOG_FILE="$HOME/health_check.log"
status=0

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') $*" | tee -a "$LOG_FILE"
}

check_disk() {
    local usage
    usage=$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')
    if [[ "$usage" -ge "$DISK_LIMIT" ]]; then
        log "WARNING: disk usage on / is ${usage}% (limit ${DISK_LIMIT}%)"
        status=1
    else
        log "OK: disk usage on / is ${usage}%"
    fi
}

check_memory() {
    local usage
    usage=$(free | awk '/^Mem:/ {printf "%d", $3/$2*100}')
    if [[ "$usage" -ge "$MEM_LIMIT" ]]; then
        log "WARNING: memory usage is ${usage}% (limit ${MEM_LIMIT}%)"
        status=1
    else
        log "OK: memory usage is ${usage}%"
    fi
}

check_load() {
    local load cpus
    load=$(cut -d' ' -f1 /proc/loadavg)
    cpus=$(nproc)
    if awk -v l="$load" -v c="$cpus" 'BEGIN {exit !(l > c)}'; then
        log "WARNING: load average $load is higher than CPU count $cpus"
        status=1
    else
        log "OK: load average $load ($cpus CPUs)"
    fi
}

check_services() {
    local svc
    for svc in "${SERVICES[@]}"; do
        if systemctl is-active --quiet "$svc"; then
            log "OK: service $svc is running"
        else
            log "WARNING: service $svc is NOT running"
            status=1
        fi
    done
}

log "===== Health check on $(hostname) ====="
check_disk
check_memory
check_load
check_services
log "===== Done (exit status $status) ====="
exit "$status"
