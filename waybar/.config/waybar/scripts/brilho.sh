#!/usr/bin/env bash
# Brilho da tela: janela com uma barra que você arrasta (e bateria no topo)
pkill -f 'yad --scale --title=Brilho' && exit 0   # clicar de novo fecha

cur=$(brightnessctl -m 2>/dev/null | awk -F, 'NR==1{gsub(/%/,"",$4); print $4}')
cur=${cur:-50}

PS_DIR="${POWER_SUPPLY_DIR:-/sys/class/power_supply}"
bat=$(ls "$PS_DIR" 2>/dev/null | grep -m1 '^BAT' || true)
info="Brilho da tela"
if [[ -n "$bat" ]]; then
  cap=$(<"$PS_DIR/$bat/capacity"); st=$(<"$PS_DIR/$bat/status")
  case "$st" in
    Charging) st="carregando" ;; Discharging) st="descarregando" ;;
    Full) st="carga completa" ;; "Not charging") st="conectado" ;;
  esac
  info="Bateria ${cap}%  ·  ${st}"$'\n'"Brilho da tela"
fi

yad --scale --title=Brilho --css='window, dialog, .background { background-color: rgba(20, 20, 20, 0.92); }' \
    --text="$info" --text-align=center \
    --min-value=5 --max-value=100 --value="$cur" --step=5 --print-partial \
    --width=380 --button='Fechar:0' 2>/dev/null |
  while read -r v; do brightnessctl -q set "${v}%"; done
