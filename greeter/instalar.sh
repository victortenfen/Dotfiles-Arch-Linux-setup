#!/bin/bash
# Instala o login gráfico (ReGreet) com o wallpaper e silencia o boot.
# Rodar com: sudo bash ~/dotfiles/greeter/instalar.sh
set -euo pipefail
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "Rode com sudo"; exit 1; }

BK=/etc/greetd/backup-$(date +%F-%H%M%S)
echo ">> Backup dos arquivos atuais em $BK"
mkdir -p "$BK"
[ -f /etc/greetd/config.toml ] && cp -a /etc/greetd/config.toml "$BK/"
[ -f /etc/default/grub ] && cp -a /etc/default/grub "$BK/grub"

echo ">> Instalando greetd + ReGreet + sway"
pacman -S --needed --noconfirm greetd greetd-regreet sway

echo ">> Wallpaper do login"
# do usuário: assim o wengine/wall trocam o fundo do login sem senha
install -o "${SUDO_USER:-root}" -Dm644 archwallpaperazul.jpg /usr/share/backgrounds/greeter/archwallpaperazul.jpg

echo ">> Configs do greetd/ReGreet"
install -m644 regreet.toml      /etc/greetd/regreet.toml
install -m644 regreet.css       /etc/greetd/regreet.css
install -m644 sway-regreet.conf /etc/greetd/sway-regreet.conf
install -m755 start-greeter.sh  /etc/greetd/start-greeter.sh
install -m644 config.toml       /etc/greetd/config.toml

echo ">> Só Hyprland no login (sem opção Sway)"
bash so-hyprland.sh

# Pastas de log/estado do ReGreet (lembra último usuário e sessão)
install -d -o greeter -g greeter -m755 /var/log/regreet /var/cache/regreet /var/lib/regreet

echo ">> Ativando a tela de login no boot"
# greetd vira o display-manager.service (substitui o login de texto do tty1)
systemctl enable greetd.service

echo ">> Proteção: reativa o greetd se algum pacote desativá-lo ao ser removido"
install -Dm755 greetd-guard      /usr/local/bin/greetd-guard
install -Dm644 greetd-guard.hook /etc/pacman.d/hooks/greetd-guard.hook

echo ">> Console do kernel silencioso"
install -m644 99-quiet-console.conf /etc/sysctl.d/99-quiet-console.conf

echo ">> Parâmetros extras de boot no GRUB"
for p in rd.systemd.show_status=false udev.log_level=3; do
  grep -q "GRUB_CMDLINE_LINUX_DEFAULT=.*$p" /etc/default/grub || \
    sed -i "s/^GRUB_CMDLINE_LINUX_DEFAULT=\"\(.*\)\"/GRUB_CMDLINE_LINUX_DEFAULT=\"\1 $p\"/" /etc/default/grub
done
grep ^GRUB_CMDLINE_LINUX_DEFAULT /etc/default/grub
grub-mkconfig -o /boot/grub/grub.cfg

echo
echo "Pronto. Reinicie para testar. Para voltar ao login antigo:"
echo "  sudo cp $BK/config.toml /etc/greetd/config.toml"
