#!/bin/bash
# Deixa o login do Hyprland 100% silencioso:
#  - a única sessão "Hyprland" do ReGreet passa a ser o wrapper que manda o log para ~/.cache
#  - some o "Welcome to Hyprland!" + logo ASCII que o start-hyprland imprime no TTY1
#  - updates do pacote hyprland não trazem de volta as sessões barulhentas
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Rode com sudo"; exit 1; }

S=/usr/share/wayland-sessions

# 1) Wrapper: limpa o TTY e joga TODA a saída para o log
cat > /usr/local/bin/hyprland-session <<'EOF'
#!/bin/sh
# Sessão Hyprland silenciosa: nada de texto no TTY durante o login
printf '\033[2J\033[H\033[?25l' 2>/dev/null
mkdir -p "$HOME/.cache"
exec /usr/bin/start-hyprland > "$HOME/.cache/hyprland-session.log" 2>&1 </dev/null
EOF
chmod 755 /usr/local/bin/hyprland-session

# 2) A sessão silenciosa passa a se chamar "Hyprland" (o ReGreet já lembra esse nome)
cat > "$S/hyprland-session.desktop" <<'EOF'
[Desktop Entry]
Name=Hyprland
Comment=Hyprland (login silencioso)
Exec=/usr/local/bin/hyprland-session
Type=Application
DesktopNames=Hyprland
Keywords=tiling;wayland;compositor;
EOF

# 3) Remove as sessões do pacote que imprimem no TTY
rm -f "$S/hyprland.desktop" "$S/hyprland-uwsm.desktop"

# 4) Impede que updates do hyprland recriem essas sessões
if ! grep -q 'usr/share/wayland-sessions/hyprland.desktop' /etc/pacman.conf; then
    cp /etc/pacman.conf /etc/pacman.conf.bak-silencio
    sed -i '/^\[options\]/a NoExtract = usr/share/wayland-sessions/hyprland.desktop usr/share/wayland-sessions/hyprland-uwsm.desktop' /etc/pacman.conf
fi

echo "Pronto. Sessões disponíveis agora:"
grep -H '^Name=' "$S"/*.desktop
