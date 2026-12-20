#!/usr/bin/env bash
# Áudio: abre o pavucontrol com o tema translúcido das janelas da barra. Clicar de novo fecha.
pkill -x pavucontrol && exit 0
GTK_THEME=Waybar-Popup setsid -f pavucontrol >/dev/null 2>&1
