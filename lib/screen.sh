#!/usr/bin/env bash
# screen.sh — определение рабочей области активного монитора
# (с учётом reserved area: waybar, gaps и т.п.)

# Выводит 4 числа через пробел: x_min y_min x_max y_max
# для активного (focused) монитора.
get_workarea() {
    local mon
    mon=$(hyprctl monitors -j | jq -c '.[] | select(.focused == true)')

    if [[ -z "$mon" ]]; then
        echo "screen.sh: не найден активный монитор" >&2
        return 1
    fi

    local x y width height
    x=$(jq -r '.x' <<<"$mon")
    y=$(jq -r '.y' <<<"$mon")
    width=$(jq -r '.width' <<<"$mon")
    height=$(jq -r '.height' <<<"$mon")

    local reserved_left reserved_top reserved_right reserved_bottom
    reserved_left=$(jq -r '.reserved[0]' <<<"$mon")
    reserved_top=$(jq -r '.reserved[1]' <<<"$mon")
    reserved_right=$(jq -r '.reserved[2]' <<<"$mon")
    reserved_bottom=$(jq -r '.reserved[3]' <<<"$mon")

    # gaps_out: "top right bottom left"
    local gaps_out gap_top gap_right gap_bottom gap_left
    gaps_out=$(hyprctl getoption general:gaps_out -j | jq -r '.custom')
    read -r gap_top gap_right gap_bottom gap_left <<<"$gaps_out"
    gap_top=${gap_top:-0}; gap_right=${gap_right:-0}
    gap_bottom=${gap_bottom:-0}; gap_left=${gap_left:-0}

    local x_min=$((x + reserved_left + gap_left))
    local y_min=$((y + reserved_top + gap_top))
    local x_max=$((x + width - reserved_right - gap_right))
    local y_max=$((y + height - reserved_bottom - gap_bottom))

    echo "$x_min $y_min $x_max $y_max"
}
