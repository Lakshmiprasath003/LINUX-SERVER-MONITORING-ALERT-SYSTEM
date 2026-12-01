#!/bin/bash

# common.sh - shared settings and functions

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "$BASE_DIR/config/monitor.conf"

[ -f "$BASE_DIR/config/secrets.env" ] && source "$BASE_DIR/config/secrets.env"

LOG_DIR="$BASE_DIR/logs"
STATE_DIR="$BASE_DIR/state"

mkdir -p "$LOG_DIR" "$STATE_DIR"

# log LEVEL MESSAGE

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') [$1] $2" >> "$LOG_DIR/monitor.log"
}

# send_alert KEY MESSAGE

send_alert() {
    local key="$1" message="$2"
    local stamp="$STATE_DIR/$key.last"

    local now
    now=$(date +%s)

    if [ -f "$stamp" ]; then
        local last
        last=$(cat "$stamp")

        if [ $((now - last)) -lt $((ALERT_COOLDOWN_MIN * 60)) ]; then
            log INFO "Alert '$key' suppressed (cooldown active)"
            return 0
        fi
    fi

    echo "$now" > "$stamp"

    log ALERT "$message"

    if [ -n "$TELEGRAM_BOT_TOKEN" ] && [ -n "$TELEGRAM_CHAT_ID" ]; then
        curl -s -X POST \
            "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
            -d chat_id="$TELEGRAM_CHAT_ID" \
            -d text="[$(hostname)] $message" > /dev/null
    fi
}