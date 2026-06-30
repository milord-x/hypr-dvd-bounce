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

run_loop() {
    local running=1
    trap 'running=0' TERM INT

    local frame_delay
    frame_delay=$(awk -v fps="$DVD_FPS" 'BEGIN { printf "%.4f", 1 / fps }')

    while (( running )); do
        read -r x_min y_min x_max y_max < <(get_workarea)

        local windows
        windows=$(get_windows)

        local addrs=()
        local held_addrs=""
        while IFS= read -r addr; do
            [[ -z "$addr" ]] && continue
            addrs+=("$addr")

            local w h
            w=$(jq -r --arg a "$addr" '.[] | select(.address == $a) | .width' <<<"$windows")
            h=$(jq -r --arg a "$addr" '.[] | select(.address == $a) | .height' <<<"$windows")
            local cur_x cur_y
            cur_x=$(jq -r --arg a "$addr" '.[] | select(.address == $a) | .x' <<<"$windows")
            cur_y=$(jq -r --arg a "$addr" '.[] | select(.address == $a) | .y' <<<"$windows")

            physics_init_window "$addr" "$cur_x" "$cur_y" "$w" "$h"

            # если реальная позиция окна не совпадает с той, что мы поставили
            # в прошлом кадре — окно сейчас тащит пользователь (SUPER+ЛКМ).
            # Отдаём ему управление: синхронизируем физику с реальностью и
            # не применяем движение в этом кадре.
            if [[ -n "${WIN_X[$addr]+set}" ]] && (( cur_x != WIN_X[$addr] || cur_y != WIN_Y[$addr] )); then
                WIN_X[$addr]=$cur_x
                WIN_Y[$addr]=$cur_y
                held_addrs+=" $addr "
            fi

            WIN_W[$addr]=$w
            WIN_H[$addr]=$h
        done < <(jq -r '.[].address' <<<"$windows")

        physics_resolve_all_collisions addrs

        # забыть состояние окон, которых больше нет на воркспейсе (закрылись/перенесены)
        for known_addr in "${!WIN_VX[@]}"; do
            if [[ ! " ${addrs[*]} " == *" $known_addr "* ]]; then
                physics_forget_window "$known_addr"
            fi
        done

        for addr in "${addrs[@]}"; do
            [[ "$held_addrs" == *" $addr "* ]] && continue
            physics_step_bounds "$addr" "$x_min" "$y_min" "$x_max" "$y_max"
            hyprctl dispatch movewindowpixel "exact ${WIN_X[$addr]} ${WIN_Y[$addr]},address:$addr" >/dev/null
        done

        sleep "$frame_delay" || true
    done
}

start_bounce() {
    if is_running; then
        echo "DVD bounce: уже запущено"
        return
    fi

    # все окна на активном воркспейсе переводим в floating,
    # иначе hyprctl movewindowpixel не сможет их свободно двигать
    local windows
    windows=$(get_windows)
    while IFS=$'\t' read -r addr floating; do
        [[ -z "$addr" ]] && continue
        ensure_floating "$addr" "$floating"
    done < <(jq -r '.[] | "\(.address)\t\(.floating)"' <<<"$windows")

    run_loop &
    disown
    echo $! > "$DVD_PID_FILE"
    echo "DVD bounce: запущено (pid $(cat "$DVD_PID_FILE"))"
}

case "${1:-toggle}" in
    start)
        start_bounce
        ;;
    stop)
        stop_bounce
        ;;
    toggle)
        if is_running; then
            stop_bounce
        else
            start_bounce
        fi
        ;;
    *)
        echo "Использование: $0 [start|stop|toggle]" >&2
        exit 1
        ;;
esac
