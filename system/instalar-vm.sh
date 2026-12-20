#!/usr/bin/env bash
# Instala o virt-manager (QEMU/KVM): máquinas virtuais rápidas, nativas do Linux.
# Rodar como usuário normal (pede a senha do sudo):  bash ~/dotfiles/system/instalar-vm.sh
# Seguro rodar mais de uma vez. Numa formatação, o install.sh já faz isto sozinho.
set -euo pipefail
[[ $EUID -eq 0 ]] && { echo "Não rode com sudo; o script pede a senha quando precisar."; exit 1; }
passo() { printf '\n\e[32m==>\e[0m %s\n' "$*"; }

passo "1/5 Instalando virt-manager, QEMU, libvirt e firmware UEFI/TPM (para testar Windows 11 também)"
sudo pacman -Syu --needed virt-manager qemu-desktop libvirt dnsmasq edk2-ovmf swtpm

passo "2/5 Ligando o serviço das VMs e dando permissão ao seu usuário"
sudo systemctl enable --now libvirtd.service
sudo usermod -aG libvirt "$USER"

passo "3/5 Ligando a rede das VMs (NAT 'default') para iniciar sozinha"
sudo virsh net-autostart default >/dev/null
sudo virsh net-start default 2>/dev/null || true   # já ativa? tudo bem

passo "4/5 Liberando no firewall (ufw) só a rede interna das VMs (virbr0)"
if command -v ufw >/dev/null; then
  sudo ufw allow in on virbr0 comment 'VMs: DHCP/DNS do libvirt' >/dev/null
  sudo ufw route allow in on virbr0 comment 'VMs: internet' >/dev/null
  sudo ufw route allow out on virbr0 comment 'VMs: respostas' >/dev/null
  echo "Regras adicionadas (o resto continua bloqueado)."
fi

passo "5/5 Conferindo"
systemctl is-active libvirtd.service | sed 's/^/  libvirtd: /'
sudo virsh net-list --all | sed -n '3p' | sed 's/^/  rede: /'
[[ -r /dev/kvm ]] && echo "  ✔ KVM disponível (aceleração por hardware)"
echo
echo "Pronto. SAIA e ENTRE de novo na sessão (ou reinicie) para o grupo 'libvirt' valer."
echo "Depois abra o 'Gerenciador de Máquinas Virtuais' (virt-manager) pelo rofi."
