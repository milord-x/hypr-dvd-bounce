#!/usr/bin/env bash
# physics.sh — bounce-движок: отскок окон от границ экрана

# Состояние окон хранится в ассоциативных массивах, ключ — адрес окна.
declare -gA WIN_X WIN_Y WIN_W WIN_H WIN_VX WIN_VY

# Инициализирует состояние окна случайным вектором скорости,
# если оно ещё не отслеживается.
physics_init_window() {
    local addr="$1" x="$2" y="$3" w="$4" h="$5"

    if [[ -z "${WIN_VX[$addr]+set}" ]]; then
        WIN_X[$addr]=$x
        WIN_Y[$addr]=$y
        WIN_W[$addr]=$w
        WIN_H[$addr]=$h
        # случайное направление: либо +DVD_SPEED, либо -DVD_SPEED по каждой оси
        WIN_VX[$addr]=$(( (RANDOM % 2 == 0 ? 1 : -1) * DVD_SPEED ))
        WIN_VY[$addr]=$(( (RANDOM % 2 == 0 ? 1 : -1) * DVD_SPEED ))
    fi
}

# Убирает окно из отслеживания (закрылось/исчезло с воркспейса)
physics_forget_window() {
    local addr="$1"
    unset WIN_X[$addr] WIN_Y[$addr] WIN_W[$addr] WIN_H[$addr] WIN_VX[$addr] WIN_VY[$addr]
}

# Считает один шаг движения окна с отскоком от границ x_min y_min x_max y_max.
# Обновляет WIN_X/WIN_Y/WIN_VX/WIN_VY[addr] на месте.
physics_step_bounds() {
    local addr="$1" x_min="$2" y_min="$3" x_max="$4" y_max="$5"

    local nx=$(( WIN_X[$addr] + WIN_VX[$addr] ))
    local ny=$(( WIN_Y[$addr] + WIN_VY[$addr] ))
    local w=${WIN_W[$addr]} h=${WIN_H[$addr]}

    if (( nx < x_min )); then
        nx=$x_min
        WIN_VX[$addr]=$(( -WIN_VX[$addr] ))
    elif (( nx + w > x_max )); then
        nx=$(( x_max - w ))
        WIN_VX[$addr]=$(( -WIN_VX[$addr] ))
    fi

    if (( ny < y_min )); then
        ny=$y_min
        WIN_VY[$addr]=$(( -WIN_VY[$addr] ))
    elif (( ny + h > y_max )); then
        ny=$(( y_max - h ))
        WIN_VY[$addr]=$(( -WIN_VY[$addr] ))
    fi

    WIN_X[$addr]=$nx
    WIN_Y[$addr]=$ny
}

# Проверяет пересечение двух прямоугольников (AABB).
# Возвращает 0 (true), если окна addr1 и addr2 перекрываются.
physics_aabb_overlap() {
    local addr1="$1" addr2="$2"

    local ax1=${WIN_X[$addr1]} ay1=${WIN_Y[$addr1]}
    local ax2=$(( ax1 + WIN_W[$addr1] )) ay2=$(( ay1 + WIN_H[$addr1] ))

    local bx1=${WIN_X[$addr2]} by1=${WIN_Y[$addr2]}
    local bx2=$(( bx1 + WIN_W[$addr2] )) by2=$(( by1 + WIN_H[$addr2] ))

    if (( ax1 < bx2 && ax2 > bx1 && ay1 < by2 && ay2 > by1 )); then
        return 0
    fi
    return 1
}
