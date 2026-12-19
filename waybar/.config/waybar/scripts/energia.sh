#!/usr/bin/env bash
# Menu de bateria e brilho (e perfil de energia, se o power-profiles-daemon estiver instalado)
DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
source "$DIR/common.sh"
close_if_open
export LC_ALL=C

PS_DIR="${POWER_SUPPLY_DIR:-/sys/class/power_supply}"
bat=$(ls "$PS_DIR" 2>/dev/null | grep -m1 '^BAT' || true)
bright() { brightnessctl -m 2>/dev/null | awk -F, 'NR==1{gsub(/%/,"",$4); print $4}'; }

labels=(); acts=()
add() { labels+=("$1"); acts+=("$2"); }

while true; do
  labels=(); acts=()
  b=$(bright); b=${b:-0}
  if [[ -n "$bat" ]]; then
    cap=$(<"$PS_DIR/$bat/capacity"); st=$(<"$PS_DIR/$bat/status")
    case "$st" in
      Charging) st="Carregando" ;; Discharging) st="Descarregando" ;;
      Full) st="Carga completa" ;; "Not charging") st="Conectado à energia" ;;
    esac
    msg="󰁹  Bateria ${cap}%  ·  ${st}"
  else
    msg="󰁹  Sem bateria detectada"
  fi
  msg+=$'\n'"󰃠  Brilho ${b}%"

  add "󰐕  Aumentar brilho (+10%)" b+
  add "󰍴  Diminuir brilho (-10%)" b-
  add "󰃞  10%"  b=10
  add "󰃞  25%"  b=25
  add "󰃟  50%"  b=50
  add "󰃠  75%"  b=75
  add "󰃠  100%" b=100

  if command -v powerprofilesctl >/dev/null 2>&1; then
    cur=$(powerprofilesctl get 2>/dev/null || true)
    for p in power-saver:Economia balanced:Equilibrado performance:Desempenho; do
      id="${p%%:*}"; nome="${p#*:}"
      if [[ "$id" == "$cur" ]]; then add "●  Perfil: ${nome}" "pp=$id"; else add "    Perfil: ${nome}" "pp=$id"; fi
    done
  fi

  i=$(pick "$msg" "${labels[@]}") || exit 0
  [[ -n "$i" ]] || exit 0
  case "${acts[$i]}" in
    b+)   n=$((b+10)); (( n > 100 )) && n=100; brightnessctl -q set "${n}%" ;;
    b-)   n=$((b-10)); (( n < 5 ))   && n=5;   brightnessctl -q set "${n}%" ;;
    b=*)  brightnessctl -q set "${acts[$i]#b=}%" ;;
    pp=*) powerprofilesctl set "${acts[$i]#pp=}" 2>/dev/null || notify "Energia" "Não foi possível mudar o perfil" ;;
  esac
done
