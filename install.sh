#!/usr/bin/env bash
# Instalador dos dotfiles — Arch Linux
# Uso:
#   ./install.sh               tudo: pacotes + configs + serviços
#   ./install.sh --no-packages só linka as configs (útil na máquina atual)
set -uo pipefail

DOTFILES="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%F-%H%M%S)"
STOW_PKGS=(hypr waybar pavucontrol kitty rofi mako gtk btop bin pacman yazi shell khal)   # cada pasta do repo = um "pacote" do stow
INSTALL_PACKAGES=1
[[ "${1:-}" == "--no-packages" ]] && INSTALL_PACKAGES=0

c_ok=$'\e[32m'; c_warn=$'\e[33m'; c_err=$'\e[31m'; c_off=$'\e[0m'
say()  { echo "${c_ok}==>${c_off} $*"; }
warn() { echo "${c_warn}!!${c_off}  $*"; }
die()  { echo "${c_err}xx${c_off}  $*" >&2; exit 1; }

[[ $EUID -eq 0 ]] && die "Não rode como root. O script pede sudo quando precisar."
command -v pacman >/dev/null || die "Isto é para Arch Linux (pacman não encontrado)."

read_list() { grep -vE '^\s*(#|$)' "$1" | sed 's/[[:space:]]*#.*//'; }

install_pacman() {
  say "Atualizando o sistema e instalando pacotes oficiais..."
  sudo pacman -Syu --noconfirm || warn "Falha no -Syu, continuando..."
  mapfile -t pkgs < <(read_list "$DOTFILES/packages/pacman.txt")
  if ! sudo pacman -S --needed --noconfirm "${pkgs[@]}"; then
    warn "Instalação em lote falhou; tentando um por um para achar o culpado..."
    for p in "${pkgs[@]}"; do
      sudo pacman -S --needed --noconfirm "$p" || FAILED+=("$p")
    done
  fi
}

install_yay() {
  command -v yay >/dev/null && return
  say "Instalando yay (AUR helper)..."
  local tmp; tmp="$(mktemp -d)"
  git clone https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin" \
    && (cd "$tmp/yay-bin" && makepkg -si --noconfirm) \
    || warn "Não consegui instalar o yay."
  rm -rf "$tmp"
}

install_aur() {
  mapfile -t pkgs < <(read_list "$DOTFILES/packages/aur.txt")
  [[ ${#pkgs[@]} -eq 0 ]] && return
  install_yay
  command -v yay >/dev/null || { FAILED+=("${pkgs[@]}"); return; }
  say "Instalando pacotes do AUR..."
  for p in "${pkgs[@]}"; do
    yay -S --needed --noconfirm "$p" || FAILED+=("$p")
  done
}

# Move para o backup qualquer arquivo real que atrapalharia o link do stow
backup_conflicts() {
  local pkg="$1" f rel target
  while IFS= read -r -d '' f; do
    rel="${f#"$DOTFILES/$pkg/"}"
    target="$HOME/$rel"
    [[ "$(readlink -f "$target")" == "$(readlink -f "$f")" ]] && continue
    if [[ -e "$target" && ! -L "$target" ]]; then
      mkdir -p "$BACKUP/$(dirname "$rel")"
      mv "$target" "$BACKUP/$rel"
      warn "Backup: ~/$rel -> $BACKUP/$rel"
    fi
  done < <(find "$DOTFILES/$pkg" -type f -print0)
}

# Apaga links quebrados que apontam para um repo que mudou de pasta (ex.: ~/~dotfiles -> ~/dotfiles).
# Sem isso o stow não substitui o link velho e o Hyprland fica sem config (o login volta pra tela inicial).
remove_stale_links() {
  local d l
  for d in "$HOME" "$HOME/.config" "$HOME/.local" "$HOME/.local/bin" "$HOME/.local/share" "$HOME/.local/share/themes"; do
    [[ -d "$d" ]] || continue
    while IFS= read -r -d '' l; do
      warn "Link quebrado removido: ${l/#"$HOME"/~} -> $(readlink "$l")"
      rm -f "$l"
    done < <(find "$d" -maxdepth 1 -xtype l -lname '*dotfiles*' -print0)
  done
}

link_dotfiles() {
  command -v stow >/dev/null || die "stow não instalado (sudo pacman -S stow)."
  remove_stale_links
  # pastas compartilhadas precisam ser pastas de verdade: se não existirem, o stow liga a pasta
  # inteira para dentro do repo e tudo que os apps gravarem nela (ex.: ~/.local/share/hyprland)
  # vai parar no repo
  mkdir -p "$HOME/.config" "$HOME/.local/bin" "$HOME/.local/share/themes"
  say "Linkando configs com stow..."
  for pkg in "${STOW_PKGS[@]}"; do
    backup_conflicts "$pkg"
    stow --restow --dir="$DOTFILES" --target="$HOME" "$pkg" || warn "stow falhou em: $pkg"
  done
  # atalho para reaplicar o login silencioso (o script mora em system/, fora do stow)
  mkdir -p "$HOME/.local/bin"
  ln -sfn "$DOTFILES/system/silenciar-login-hyprland.sh" "$HOME/.local/bin/silenciar-login-hyprland.sh"
  # garante ~/.local/bin no PATH (bash e zsh)
  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    [[ -f "$rc" ]] || continue
    grep -q 'dotfiles-path' "$rc" || \
      echo 'export PATH="$HOME/.local/bin:$PATH"  # dotfiles-path' >> "$rc"
    # funções do repo (ex.: 'y' para o yazi) em shell/.config/shell/dotfiles.sh
    grep -q 'dotfiles-shell' "$rc" || \
      echo '[ -f "$HOME/.config/shell/dotfiles.sh" ] && . "$HOME/.config/shell/dotfiles.sh"  # dotfiles-shell' >> "$rc"
  done
  # restaura configurações do GTK/Dolphin, se houver dump salvo
  if command -v dconf >/dev/null && [[ -s "$DOTFILES/dconf/settings.ini" ]]; then
    dconf load / < "$DOTFILES/dconf/settings.ini" && say "dconf restaurado."
  fi
}

enable_services() {
  say "Ativando serviços..."
  sudo systemctl enable --now NetworkManager.service 2>/dev/null || warn "NetworkManager não ativado."
  sudo systemctl enable --now bluetooth.service 2>/dev/null || warn "bluetooth não ativado."
  # manutenção automática: TRIM semanal do SSD e limpeza do cache de pacotes
  sudo systemctl enable --now fstrim.timer 2>/dev/null || warn "fstrim.timer não ativado."
  sudo systemctl enable --now paccache.timer 2>/dev/null || warn "paccache.timer não ativado (falta pacman-contrib?)."
  # cron: é ele que dispara os snapshots agendados do Timeshift (sem ele, nada é feito)
  sudo systemctl enable --now cronie.service 2>/dev/null || warn "cronie não ativado (snapshots do Timeshift não vão rodar)."
  # máquinas virtuais (virt-manager): serviço, permissão e rede NAT
  if command -v virsh >/dev/null; then
    sudo systemctl enable --now libvirtd.service 2>/dev/null || warn "libvirtd não ativado."
    sudo usermod -aG libvirt "$USER"
    if systemd-detect-virt --vm --quiet; then
      # dentro de uma VM a rede "default" (192.168.122.0/24) colide com a rede do host:
      # a VM perde a conexão com o host. Então não liga a rede NAT aqui.
      sudo virsh net-autostart --disable default >/dev/null 2>&1 || true
      sudo virsh net-destroy default >/dev/null 2>&1 || true
    else
      sudo virsh net-autostart default >/dev/null 2>&1 || true
    fi
  fi
  # firewall: bloqueia conexões de fora, libera as de saída
  if command -v ufw >/dev/null; then
    sudo ufw default deny incoming >/dev/null && sudo ufw default allow outgoing >/dev/null \
      && sudo ufw --force enable >/dev/null && sudo systemctl enable --now ufw.service 2>/dev/null \
      || warn "ufw não ativado."
    # libera só a rede interna das VMs (sem isso elas ficam sem internet)
    sudo ufw allow in on virbr0 >/dev/null; sudo ufw route allow in on virbr0 >/dev/null
    sudo ufw route allow out on virbr0 >/dev/null
  fi
  # Login: ReGreet com wallpaper (greeter/instalar.sh) + sessão Hyprland silenciosa
  if [[ -f "$DOTFILES/greeter/instalar.sh" ]]; then
    sudo bash "$DOTFILES/greeter/instalar.sh" || warn "login (ReGreet) não foi instalado."
  elif [[ -f "$DOTFILES/system/greetd-config.toml" ]]; then
    sudo install -Dm644 "$DOTFILES/system/greetd-config.toml" /etc/greetd/config.toml
  fi
  if [[ -f "$DOTFILES/system/silenciar-login-hyprland.sh" ]]; then
    sudo bash "$DOTFILES/system/silenciar-login-hyprland.sh" || warn "login silencioso não foi aplicado."
  else
    sudo install -Dm755 "$DOTFILES/system/hyprland-session" /usr/local/bin/hyprland-session
    sudo install -Dm644 "$DOTFILES/system/hyprland-session.desktop" /usr/share/wayland-sessions/hyprland-session.desktop
  fi
  sudo systemctl enable greetd.service 2>/dev/null || warn "greetd não ativado."
  # proteção: se algum pacote desativar o greetd ao ser removido, o hook do pacman reativa
  if [[ ! -f /etc/pacman.d/hooks/greetd-guard.hook && -f "$DOTFILES/greeter/greetd-guard" ]]; then
    sudo install -Dm755 "$DOTFILES/greeter/greetd-guard" /usr/local/bin/greetd-guard
    sudo install -Dm644 "$DOTFILES/greeter/greetd-guard.hook" /etc/pacman.d/hooks/greetd-guard.hook
  fi
  systemctl is-enabled --quiet greetd.service \
    || warn "greetd NÃO está ativado: o boot vai cair no login de texto. Rode: sudo systemctl enable greetd"
  if [[ -f "$DOTFILES/system/grub-quiet" ]]; then
    sudo install -Dm755 "$DOTFILES/system/grub-quiet" /usr/local/bin/grub-quiet
    sudo install -Dm644 "$DOTFILES/system/grub-quiet.hook" /etc/pacman.d/hooks/grub-quiet.hook
    sudo /usr/local/bin/grub-quiet || warn "grub-quiet não foi aplicado."
  fi
}

# Motor dos wallpapers animados (comando wengine). Fica por último porque compila por alguns
# minutos; se falhar, o resto do sistema já está pronto.
install_wallpaperengine() {
  say "Instalando o motor de wallpapers animados (demora alguns minutos)..."
  "$DOTFILES/wallpaperengine/instalar.sh" \
    || warn "linux-wallpaperengine não instalado. Tente depois: ~/dotfiles/wallpaperengine/instalar.sh"
}

FAILED=()
if [[ $INSTALL_PACKAGES -eq 1 ]]; then
  install_pacman
  install_aur
fi
link_dotfiles
[[ $INSTALL_PACKAGES -eq 1 ]] && enable_services
[[ $INSTALL_PACKAGES -eq 1 ]] && install_wallpaperengine

echo
if [[ ${#FAILED[@]} -gt 0 ]]; then
  warn "Pacotes que falharam: ${FAILED[*]}"
  warn "Confira o nome em https://archlinux.org/packages e corrija packages/*.txt"
fi
say "Pronto! Abra um novo terminal (ou 'source ~/.bashrc') e use o comando: dot help"
[[ -d "$BACKUP" ]] && say "Arquivos antigos guardados em: $BACKUP"
exit 0
