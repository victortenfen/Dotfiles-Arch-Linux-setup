#!/usr/bin/env bash
# Bateria: janela com nível, tempo restante, consumo, saúde e ciclos
# (se o power-profiles-daemon estiver instalado, ganha botões de perfil de energia)
pkill -f 'yad --title=Bateria' && exit 0   # clicar de novo fecha

PS_DIR="${POWER_SUPPLY_DIR:-/sys/class/power_supply}"
bat=$(ls "$PS_DIR" 2>/dev/null | grep -m1 '^BAT' || true)
if [[ -z "$bat" ]]; then
  yad --title=Bateria --text="Nenhuma bateria encontrada" --button='Fechar:0' 2>/dev/null; exit 0
fi
d="$PS_DIR/$bat"
rd() { cat "$d/$1" 2>/dev/null || true; }

cap=$(rd capacity); st=$(rd status)
if [[ -r "$d/energy_now" ]]; then            # medidas em energia (µWh) e potência (µW)
  now=$(rd energy_now); full=$(rd energy_full); design=$(rd energy_full_design); pw=$(rd power_now)
else                                         # ou em carga (µAh) e corrente (µA)
  volt=$(rd voltage_now); volt=${volt:-0}
  now=$(( $(rd charge_now || echo 0) * volt / 1000000 ))
  full=$(( $(rd charge_full || echo 0) * volt / 1000000 ))
  design=$(( $(rd charge_full_design || echo 0) * volt / 1000000 ))
  pw=$(( $(rd current_now || echo 0) * volt / 1000000 ))
fi
now=${now:-0}; full=${full:-0}; design=${design:-0}; pw=${pw:-0}; pw=${pw#-}

case "$st" in
  Charging) estado="Carregando" ;; Discharging) estado="Descarregando" ;;
  Full) estado="Carga completa" ;; "Not charging") estado="Conectada à energia" ;; *) estado="$st" ;;
esac

hm() { awk -v h="$1" 'BEGIN{ m=int(h*60+0.5); printf "%dh %02dmin", m/60, m%60 }'; }
tempo="—"
if (( pw > 0 )); then
  if [[ "$st" == Discharging ]]; then tempo="$(hm "$(awk -v n="$now" -v p="$pw" 'BEGIN{print n/p}')") restantes"
  elif [[ "$st" == Charging ]];  then tempo="$(hm "$(awk -v n="$now" -v f="$full" -v p="$pw" 'BEGIN{print (f-n)/p}')") para completar"; fi
fi
watts=$(awk -v p="$pw" 'BEGIN{printf "%.1f W", p/1000000}')
saude="—"; (( design > 0 )) && saude=$(awk -v f="$full" -v d="$design" 'BEGIN{printf "%d%%", 100*f/d}')
ciclos=$(rd cycle_count); ciclos=${ciclos:-—}

txt="<big><b>${cap}%</b></big>   ${estado}"$'\n\n'
txt+="Tempo:  ${tempo}"$'\n'
txt+="Consumo atual:  ${watts}"$'\n'
txt+="Saúde da bateria:  ${saude}"$'\n'
txt+="Ciclos de carga:  ${ciclos}"

btns=(--button='Fechar:0')
if command -v powerprofilesctl >/dev/null 2>&1; then
  atual=$(powerprofilesctl get 2>/dev/null || true)
  txt+=$'\n\n'"Perfil de energia:  ${atual:-—}"
  btns=(--button='Economia:10' --button='Equilibrado:11' --button='Desempenho:12' --button='Fechar:0')
fi

yad --title=Bateria --css='window, dialog, .background { background-color: rgba(20, 20, 20, 0.92); }' --text="$txt" --text-align=left --width=380 "${btns[@]}" 2>/dev/null
case $? in
  10) powerprofilesctl set power-saver ;;
  11) powerprofilesctl set balanced ;;
  12) powerprofilesctl set performance ;;
esac
