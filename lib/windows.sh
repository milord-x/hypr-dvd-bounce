#!/usr/bin/env bash
# windows.sh — получение списка окон на активном воркспейсе текущего монитора

# Выводит JSON-массив окон: address, x, y, width, height
# Берутся только видимые (mapped, не hidden) окна активного воркспейса.
get_windows() {
    local active_ws
    active_ws=$(hyprctl monitors -j | jq -r '.[] | select(.focused == true) | .activeWorkspace.id')

    hyprctl clients -j | jq -c --argjson ws "$active_ws" '
        [.[] | select(.mapped == true and .hidden == false and .workspace.id == $ws)
             | {
                 address: .address,
                 x: .at[0],
                 y: .at[1],
                 width: .size[0],
                 height: .size[1],
                 floating: .floating
               }]
    '
}

# Возвращает текущие x y width height одного окна по адресу
get_window_geometry() {
    local address="$1"
    hyprctl clients -j | jq -r --arg addr "$address" '
        .[] | select(.address == $addr) | "\(.at[0]) \(.at[1]) \(.size[0]) \(.size[1])"
    '
}

# Переводит окно в floating, если оно ещё не floating (нужно для свободного перемещения)
ensure_floating() {
    local address="$1"
    local is_floating="$2"
    if [[ "$is_floating" != "true" ]]; then
        hyprctl dispatch togglefloating "address:$address" >/dev/null
    fi
}
