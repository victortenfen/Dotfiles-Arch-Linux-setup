#!/usr/bin/env bash
# Monitor do sistema (CPU, memória, temperatura, processos) no btop
pkill -f 'kitty --class waybar-monitor' && exit 0   # clicar de novo fecha
setsid -f kitty --class waybar-monitor --title Monitor -e btop >/dev/null 2>&1
