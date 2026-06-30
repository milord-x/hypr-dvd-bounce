#!/usr/bin/env bash
# config.sh — настраиваемые параметры DVD bounce

# Частота обновления позиции окон (кадров в секунду).
# hyprctl dispatch — это не бесплатная операция, больше 20-25 FPS
# может начать подвисать при нескольких окнах.
DVD_FPS=15

# Скорость движения окна в пикселях за один кадр
DVD_SPEED=12

# Файл, хранящий PID запущенного цикла анимации (для toggle/stop)
DVD_PID_FILE="${XDG_RUNTIME_DIR:-/tmp}/hypr-dvd-bounce.pid"
