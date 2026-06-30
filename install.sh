#!/usr/bin/env bash
# install.sh — установка hypr-dvd-bounce в ~/.local/share
set -euo pipefail

INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/hypr-dvd-bounce"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

for dep in hyprctl jq awk; do
    if ! command -v "$dep" >/dev/null 2>&1; then
        echo "install.sh: не найдена зависимость '$dep', установите её перед продолжением" >&2
        exit 1
    fi
done

mkdir -p "$INSTALL_DIR"
cp -r "$SCRIPT_DIR/dvd-bounce.sh" "$SCRIPT_DIR/config.sh" "$SCRIPT_DIR/lib" "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/dvd-bounce.sh"

echo "Установлено в: $INSTALL_DIR"
echo
echo "Добавьте в hyprland.conf биндинг:"
echo "  bind = SUPER SHIFT, D, exec, $INSTALL_DIR/dvd-bounce.sh toggle"
