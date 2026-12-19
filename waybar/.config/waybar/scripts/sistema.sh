#!/usr/bin/env bash
# Painel do sistema: CPU, memória, temperatura e processos que mais pesam
DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
source "$DIR/common.sh"
close_if_open
export LC_ALL=C

cpu_usage() {
  local u n s i io irq sirq st t1 i1 t2 i2
  read -r _ u n s i io irq sirq st _ < /proc/stat; t1=$((u+n+s+i+io+irq+sirq+st)); i1=$((i+io))
  sleep 0.4
  read -r _ u n s i io irq sirq st _ < /proc/stat; t2=$((u+n+s+i+io+irq+sirq+st)); i2=$((i+io))
  local dt=$((t2-t1)); (( dt > 0 )) || { echo 0; return; }
  echo $(( 100 * (dt - (i2-i1)) / dt ))
}

while true; do
  cpu=$(cpu_usage)
  load=$(cut -d' ' -f1-3 /proc/loadavg)
  mem=$(awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2} END{u=t-a; printf "%.1f / %.1f GiB (%d%%)", u/1048576, t/1048576, 100*u/t}' /proc/meminfo)
  if t=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null); then temp="$((t/1000))°C"; else temp="indisponível"; fi

  labels=(); acts=()
  add() { labels+=("$1"); acts+=("$2"); }

  msg="Sistema em tempo real"
  add "󰻠  Processador (CPU):  ${cpu}%   ·   carga ${load}" noop
  add "󰍛  Memória RAM:  ${mem}" noop
  add "󰔏  Temperatura:  ${temp}" noop
  add "──  Mais uso de CPU  ──" noop
  while read -r pc pm cmd; do add "    ${pc}%   ${cmd}" noop; done \
    < <(ps -eo pcpu,pmem,comm --sort=-pcpu --no-headers | head -4)
  add "──  Mais uso de memória  ──" noop
  while read -r pc pm cmd; do add "    ${pm}%   ${cmd}" noop; done \
    < <(ps -eo pcpu,pmem,comm --sort=-pmem --no-headers | head -4)
  add "󰑐  Atualizar" refresh
  add "󰆍  Abrir o btop (detalhes completos)" btop

  i=$(pick "$msg" "${labels[@]}") || exit 0
  [[ -n "$i" ]] || exit 0
  case "${acts[$i]}" in
    btop) setsid -f kitty --title btop -e btop >/dev/null 2>&1; exit 0 ;;
  esac
done
