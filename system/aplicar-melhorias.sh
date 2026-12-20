#!/usr/bin/env bash
# Aplica NESTA máquina as melhorias de 20/12/2026 (numa formatação, o install.sh já faz tudo isto).
# Rodar como usuário normal (ele pede a senha do sudo):  bash ~/dotfiles/system/aplicar-melhorias.sh
set -euo pipefail
[[ $EUID -eq 0 ]] && { echo "Não rode com sudo; o script pede a senha quando precisar."; exit 1; }

passo() { printf '\n\e[32m==>\e[0m %s\n' "$*"; }

passo "1/6 Instalando: python-gobject, linux-lts, pacman-contrib, ufw, timeshift"
sudo pacman -S --needed --noconfirm python-gobject linux-lts pacman-contrib ufw timeshift

passo "2/6 Protegendo o que fica: sway (tela de login) e codecs de mídia GStreamer"
sudo pacman -D --asexplicit sway
# vieram junto com o gslapper, mas outros programas usam para tocar vídeo/áudio e gerar miniaturas
for p in gst-plugins-base gst-plugins-good gst-plugins-bad; do
  pacman -Q "$p" >/dev/null 2>&1 && sudo pacman -D --asexplicit "$p"
done

passo "3/6 Removendo sobras: login antigo (sysc-greet), gslapper, pacotes -debug e go"
sobras=()
for p in sysc-greet-sway sysc-greet-sway-debug gslapper gslapper-debug yay-debug go; do
  pacman -Q "$p" >/dev/null 2>&1 && sobras+=("$p")
done
if ((${#sobras[@]})); then
  sudo pacman -Rns --noconfirm "${sobras[@]}"
else
  echo "Nada para remover."
fi
pacman -Q sway greetd greetd-regreet >/dev/null || { echo "ERRO: falta pacote do login! Rode: sudo pacman -S sway greetd greetd-regreet"; exit 1; }
[[ -d "$HOME/go" ]] && rm -rf "$HOME/go" && echo "~/go apagado (cache de compilação do Go)."

passo "4/6 Ativando TRIM semanal do SSD e limpeza automática do cache de pacotes"
sudo systemctl enable --now fstrim.timer paccache.timer
sudo paccache -r      # já limpa agora, mantendo as 3 últimas versões de cada pacote

passo "5/6 Ligando o firewall (bloqueia quem tenta entrar, libera o que sai)"
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw --force enable
sudo systemctl enable --now ufw.service

passo "6/6 Atualizando o menu do GRUB (incluir o kernel reserva linux-lts)"
sudo /usr/local/bin/grub-quiet

passo "Conferindo"
powerprofilesctl get && echo "  ✔ perfis de energia funcionando"
systemctl is-active fstrim.timer paccache.timer ufw.service | paste -sd' ' | sed 's/^/  timers e firewall: /'
sudo grep -q "linux-lts" /boot/grub/grub.cfg && echo "  ✔ kernel reserva no menu do GRUB (Esc no boot > Opções avançadas)"
du -sh /var/cache/pacman/pkg | sed 's/^/  cache de pacotes agora: /'
echo
echo "Pronto. Reinicie quando puder (o kernel reserva só aparece no próximo boot)."
