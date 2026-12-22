#!/bin/sh
# /etc/greetd/start-greeter.sh — sobe o sway do greeter sem jogar log no TTY

# Tira o logo da BIOS da memória de vídeo: o kernel só o apaga quando algum caractere
# é escrito no console. Sem isto ele reaparece entre o login e o Hyprland.
printf '.\033[2J\033[H\033[?25l' 2>/dev/null

exec sway --unsupported-gpu --config /etc/greetd/sway-regreet.conf >/dev/null 2>&1
