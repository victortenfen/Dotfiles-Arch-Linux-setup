#!/usr/bin/env bash
# Calendário (khal) no kitty. Clicar de novo fecha. Ao fechar, envia as mudanças para o Google.
pkill -f 'kitty --class waybar-calendario' && exit 0
setsid -f "$HOME/.config/waybar/scripts/calendario-janela.sh" >/dev/null 2>&1
