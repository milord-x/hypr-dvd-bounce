#!/usr/bin/env bash
# dvd-bounce.sh — точка входа: запуск/остановка DVD bounce режима
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/lib/screen.sh"
source "$SCRIPT_DIR/lib/windows.sh"
source "$SCRIPT_DIR/lib/physics.sh"

is_running() {
    [[ -f "$DVD_PID_FILE" ]] && kill -0 "$(cat "$DVD_PID_FILE")" 2>/dev/null
}

stop_bounce() {
    if is_running; then
        kill "$(cat "$DVD_PID_FILE")"
        rm -f "$DVD_PID_FILE"
        echo "DVD bounce: остановлено"
    fi
}

case "${1:-toggle}" in
    stop)
        stop_bounce
        ;;
    toggle)
        if is_running; then
            stop_bounce
        else
            echo "DVD bounce: запуск ещё не реализован (см. следующие коммиты)"
        fi
        ;;
    *)
        echo "Использование: $0 [start|stop|toggle]" >&2
        exit 1
        ;;
esac
