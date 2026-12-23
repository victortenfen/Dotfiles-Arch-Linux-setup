#!/usr/bin/env bash
# Chamado pelo calendario.sh: abre a janela, espera fechar e sincroniza
kitty --class waybar-calendario --title Agenda -o background_opacity=0.92 -e "$HOME/.local/bin/agenda"
command -v vdirsyncer >/dev/null && "$HOME/.local/bin/agenda" sync
