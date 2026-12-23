#!/usr/bin/env bash
# Rede: abre o nmtui numa janela do kitty, com cores neutras e fundo translúcido. Clicar de novo fecha.
pkill -f 'kitty --class waybar-rede' && exit 0
export NEWT_COLORS='
root=white,black
roottext=white,black
window=white,black
border=lightgray,black
shadow=black,black
title=white,black
button=black,lightgray
actbutton=black,white
checkbox=white,black
actcheckbox=black,lightgray
entry=white,black
disentry=gray,black
label=white,black
listbox=white,black
actlistbox=black,lightgray
sellistbox=white,black
actsellistbox=black,lightgray
textbox=white,black
acttextbox=black,lightgray
helpline=lightgray,black
emptyscale=,black
fullscale=,lightgray
compactbutton=white,black
'
# a cor "black" do newt é a color0 do kitty (#1c1c1c): deixamos ela translúcida
setsid -f kitty --class waybar-rede --title Rede \
  -o 'transparent_background_colors=#1c1c1c@0.92' \
  -o background_opacity=0.92 \
  -e nmtui >/dev/null 2>&1
