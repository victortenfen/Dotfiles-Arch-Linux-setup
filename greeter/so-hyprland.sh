#!/bin/bash
# Deixa só o Hyprland no login: tira a sessão "Sway" e esconde o seletor de sessão.
# O pacote sway continua instalado porque a tela de login (ReGreet) roda dentro dele.
# Rodar com: sudo bash ~/dotfiles/greeter/so-hyprland.sh   (o instalar.sh já chama)
set -euo pipefail
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "Rode com sudo"; exit 1; }

SESSAO=usr/share/wayland-sessions/sway.desktop
STATE=/var/lib/regreet/state.toml

[ -e /usr/share/wayland-sessions/hyprland-session.desktop ] || \
  echo "AVISO: hyprland-session.desktop ainda não existe (o install.sh cria)."

# NoExtract: o pacman não recria a opção quando o sway atualizar
grep -qE "^NoExtract.*$SESSAO" /etc/pacman.conf || \
  sed -i "/^\[options\]/a NoExtract = $SESSAO" /etc/pacman.conf
rm -f "/$SESSAO"

# O ReGreet lembra a última sessão; se for "Sway", o login ficaria sem sessão escolhida
[ ! -f "$STATE" ] || sed -i 's/= "Sway"$/= "Hyprland"/' "$STATE"

install -m644 regreet.css /etc/greetd/regreet.css
echo "✔ Login só com Hyprland."
