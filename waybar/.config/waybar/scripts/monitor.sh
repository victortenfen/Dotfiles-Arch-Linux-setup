#!/usr/bin/env bash
# Monitor do sistema (CPU, memória, temperatura, processos) no btop
pkill -f 'kitty --class waybar-monitor' && exit 0   # clicar de novo fecha
setsid -f kitty --class waybar-monitor --title Monitor -o background_opacity=0.92 -e btop >/dev/null 2>&1
