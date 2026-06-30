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

    # workarea меняется только при смене/реконфигурации монитора —
    # пересчитываем раз в секунду, а не каждый кадр, чтобы не тратить
    # на это большую часть кадрового бюджета
    local workarea_interval=$DVD_FPS
    local frame_count=0
    local x_min y_min x_max y_max
    read -r x_min y_min x_max y_max < <(get_workarea)

    while (( running )); do
        if (( frame_count % workarea_interval == 0 )); then
            read -r x_min y_min x_max y_max < <(get_workarea)
        fi
        frame_count=$(( frame_count + 1 ))

        local windows
        windows=$(get_windows)

        local addrs=()
        local held_addrs=""
        while IFS=$'\t' read -r addr cur_x cur_y w h; do
            [[ -z "$addr" ]] && continue
            addrs+=("$addr")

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
        done < <(jq -r '.[] | "\(.address)\t\(.x)\t\(.y)\t\(.width)\t\(.height)"' <<<"$windows")

        physics_resolve_all_collisions addrs

        # забыть состояние окон, которых больше нет на воркспейсе (закрылись/перенесены)
        for known_addr in "${!WIN_VX[@]}"; do
            if [[ ! " ${addrs[*]} " == *" $known_addr "* ]]; then
                physics_forget_window "$known_addr"
            fi
        done

        local batch=""
        for addr in "${addrs[@]}"; do
            [[ "$held_addrs" == *" $addr "* ]] && continue
            physics_step_bounds "$addr" "$x_min" "$y_min" "$x_max" "$y_max"
            batch+="dispatch movewindowpixel exact ${WIN_X[$addr]} ${WIN_Y[$addr]},address:$addr ; "
        done
        [[ -n "$batch" ]] && hyprctl --batch "$batch" >/dev/null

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
