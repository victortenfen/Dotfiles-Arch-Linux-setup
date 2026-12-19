#!/usr/bin/env bash
# Menu de áudio: volume, mudo, saída e microfone
DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
source "$DIR/common.sh"
close_if_open
export LC_ALL=C   # pactl traduz os rótulos; em C fica previsível

vol()   { pactl get-sink-volume @DEFAULT_SINK@ | grep -oE '[0-9]+%' | head -1 | tr -d '%'; }
muted() { pactl get-sink-mute @DEFAULT_SINK@ | awk '{print $2}'; }
devs()  { pactl list "$1" | awk '/^\tName: /{n=$2} /^\tDescription: /{sub(/^\tDescription: /,""); print n "\t" $0}'; }
default_desc() { local d; d=$(pactl get-default-"$1"); devs "$2" | awk -F'\t' -v d="$d" '$1==d{print $2; exit}'; }

pick_device() {   # $1 = sink | source
  local kind="$1" cur n d i
  local names=() labels=()
  cur=$(pactl get-default-"$kind")
  while IFS=$'\t' read -r n d; do
    [[ "$kind" == source && "$n" == *.monitor ]] && continue
    names+=("$n")
    if [[ "$n" == "$cur" ]]; then labels+=("●  $d"); else labels+=("    $d"); fi
  done < <(devs "${kind}s")
  [[ ${#names[@]} -gt 0 ]] || return 0
  i=$(pick "Escolha o dispositivo" "${labels[@]}") || return 0
  [[ -n "$i" ]] || return 0
  pactl set-default-"$kind" "${names[$i]}"
  if [[ "$kind" == sink ]]; then   # leva também o que já está tocando
    while read -r id _; do pactl move-sink-input "$id" "${names[$i]}" 2>/dev/null || true; done \
      < <(pactl list short sink-inputs)
  fi
}

labels=(); acts=()
add() { labels+=("$1"); acts+=("$2"); }

while true; do
  v=$(vol); m=$(muted)
  labels=(); acts=()
  out=$(default_desc sink sinks | esc)
  if [[ "$m" == yes ]]; then
    msg="󰝟  Mudo  ·  volume ${v}%"$'\n'"󰓃  ${out}"
    add "󰕾  Ativar o som" mute
  else
    msg="󰕾  Volume ${v}%"$'\n'"󰓃  ${out}"
    add "󰝟  Silenciar" mute
  fi
  add "󰝝  Aumentar volume (+5%)" up
  add "󰝞  Diminuir volume (-5%)" down
  add "󰕿  25%"  v=25
  add "󰖀  50%"  v=50
  add "󰕾  75%"  v=75
  add "󰕾  100%" v=100
  add "󰓃  Escolher saída de áudio" out
  add "󰍬  Escolher microfone" in
  add "󰒓  Mixer avançado" mixer

  i=$(pick "$msg" "${labels[@]}") || exit 0
  [[ -n "$i" ]] || exit 0
  case "${acts[$i]}" in
    mute)  pactl set-sink-mute @DEFAULT_SINK@ toggle ;;
    up)    n=$((v+5));  (( n > 100 )) && n=100; pactl set-sink-volume @DEFAULT_SINK@ "${n}%" ;;
    down)  n=$((v-5));  (( n < 0 ))   && n=0;   pactl set-sink-volume @DEFAULT_SINK@ "${n}%" ;;
    v=*)   pactl set-sink-volume @DEFAULT_SINK@ "${acts[$i]#v=}%"; pactl set-sink-mute @DEFAULT_SINK@ 0 ;;
    out)   pick_device sink ;;
    in)    pick_device source ;;
    mixer) setsid -f pavucontrol >/dev/null 2>&1; exit 0 ;;
  esac
done
