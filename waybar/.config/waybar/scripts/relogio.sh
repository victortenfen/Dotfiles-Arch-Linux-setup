#!/usr/bin/env bash
# Relógio: cronômetro e temporizador. Clicar de novo esconde (a contagem continua).
pkill -USR1 -f 'python3 .*/waybar/scripts/relogio\.py$' && exit 0
GTK_THEME=Waybar-Popup setsid -f python3 "$HOME/.config/waybar/scripts/relogio.py" >/dev/null 2>&1
