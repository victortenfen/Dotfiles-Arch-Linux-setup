#!/usr/bin/env bash
# Menu de energia da Waybar (usa rofi). Clicar de novo fecha o menu.
pgrep -x rofi >/dev/null && { pkill -x rofi; exit 0; }

opcoes="󰐥  Desligar
󰜉  Reiniciar
󰤄  Suspender
󰍃  Sair da sessão
󰅖  Cancelar"

escolha=$(printf '%s' "$opcoes" | rofi -dmenu -i -no-custom -p "Energia" \
  -theme-str 'window {width: 260px;} listview {lines: 5;} inputbar {enabled: false;}')

case "$escolha" in
  *Desligar*)  systemctl poweroff ;;
  *Reiniciar*) systemctl reboot ;;
  *Suspender*) systemctl suspend ;;
  *Sair*)      loginctl terminate-user "$USER" ;;
esac
