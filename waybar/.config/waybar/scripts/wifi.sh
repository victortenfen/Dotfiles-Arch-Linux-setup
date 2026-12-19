#!/usr/bin/env bash
# Menu de Wi-Fi: redes, conectar, ligar/desligar
DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
source "$DIR/common.sh"
close_if_open
export LC_ALL=C   # nmcli traduz valores (enabled/ativado); em C fica previsível

PW_THEME='
window { location: 3; anchor: 3; x-offset: -10px; y-offset: 52px; width: 380px; }
mainbox { children: [ inputbar ]; }
'

wifi_dev() { nmcli -t --escape no -f DEVICE,TYPE dev | awk -F: '$2=="wifi"{print $1; exit}'; }

connect() {   # connect <seguranca> <ssid>
  local sec="$1" ssid="$2" pw
  if nmcli -t --escape no -f NAME connection show | grep -Fxq "$ssid"; then
    notify "Wi-Fi" "Conectando a $ssid..."
    if nmcli connection up id "$ssid" >/dev/null 2>&1; then notify "Wi-Fi" "Conectado a $ssid"
    else notify "Wi-Fi" "Falha ao conectar a $ssid"; fi
  elif [[ "$sec" == "--" || -z "$sec" ]]; then
    if nmcli dev wifi connect "$ssid" >/dev/null 2>&1; then notify "Wi-Fi" "Conectado a $ssid"
    else notify "Wi-Fi" "Falha ao conectar a $ssid"; fi
  else
    pw=$(rofi -dmenu -password -p "󰌾  Senha" -theme-str "$PW_THEME" </dev/null) || return 0
    [[ -n "$pw" ]] || return 0
    notify "Wi-Fi" "Conectando a $ssid..."
    if nmcli dev wifi connect "$ssid" password "$pw" >/dev/null 2>&1; then notify "Wi-Fi" "Conectado a $ssid"
    else notify "Wi-Fi" "Falha ao conectar (senha incorreta?)"; fi
  fi
}

labels=(); acts=()
add() { labels+=("$1"); acts+=("$2"); }

nmcli dev wifi rescan >/dev/null 2>&1 &   # atualiza a lista em segundo plano

while true; do
  labels=(); acts=()
  radio=$(nmcli radio wifi)
  if [[ "$radio" != enabled ]]; then
    msg="󰖪  Wi-Fi desligado"
    add "󰖩  Ligar Wi-Fi" on
  else
    active=$(nmcli -t --escape no -f ACTIVE,SSID dev wifi list --rescan no | awk -F: '$1=="yes"{sub(/^yes:/,""); print; exit}')
    if [[ -n "$active" ]]; then msg="󰖩  Conectado a $(printf '%s' "$active" | esc)"; else msg="󰖩  Sem conexão"; fi
    add "󰖪  Desligar Wi-Fi" off
    add "󰑐  Procurar redes" rescan
    [[ -n "$active" ]] && add "󰅖  Desconectar" disc
    declare -A seen=()
    while IFS=: read -r inuse signal sec ssid; do
      [[ -n "$ssid" ]] || continue
      [[ -z "${seen[$ssid]:-}" ]] || continue
      seen[$ssid]=1
      mark="   "; [[ "$inuse" == "*" ]] && mark="●  "
      lock=" "; [[ "$sec" != "--" && -n "$sec" ]] && lock="󰌾"
      add "${mark}${ssid}   ${signal}%  ${lock}" "net|${sec}|${ssid}"
    done < <(nmcli -t --escape no -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan no | sort -t: -k2 -nr)
    unset seen
  fi
  add "󰒓  Configurações avançadas" adv

  i=$(pick "$msg" "${labels[@]}") || exit 0
  [[ -n "$i" ]] || exit 0
  a="${acts[$i]}"
  case "$a" in
    on)     nmcli radio wifi on; sleep 1 ;;
    off)    nmcli radio wifi off ;;
    rescan) nmcli dev wifi rescan >/dev/null 2>&1; sleep 2 ;;
    disc)   nmcli dev disconnect "$(wifi_dev)" >/dev/null 2>&1 ;;
    adv)    setsid -f kitty -e nmtui >/dev/null 2>&1; exit 0 ;;
    net\|*) rest="${a#net|}"; connect "${rest%%|*}" "${rest#*|}"; exit 0 ;;
  esac
done
