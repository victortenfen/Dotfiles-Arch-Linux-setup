# archinstall — instalação base com um comando

Configuração do `archinstall` (testada com a versão **4.5**, ISO 2026.12) que reproduz a base do
notebook. O resto (Hyprland, login ReGreet, configs, pacotes) vem depois com o `install.sh` dos
dotfiles.

| Arquivo | Para quê |
|---|---|
| `user_configuration.json` | **Notebook.** Apaga o `/dev/nvme0n1` e recria o disco igual ao atual |
| `user_configuration-vm.json` | **VM de teste.** Igual, mas sem disco definido: você escolhe no menu |

## Como usar (na ISO do Arch)

```bash
loadkeys br-abnt2
archinstall --config /caminho/user_configuration.json
```

Como o repo é privado, a ISO não consegue baixar direto dele. Formas fáceis de levar o arquivo:
- **pendrive:** `mount /dev/sdX1 /mnt/usb` e `archinstall --config /mnt/usb/user_configuration.json`;
- **gist secreto:** crie um gist com o conteúdo e use `archinstall --config-url <link raw do gist>`
  (não contém senha nenhuma, então pode).

O archinstall abre o menu **já preenchido**. Antes de clicar em *Install*, faltam só:
1. **Authentication → User account:** criar o usuário `mestre` com **sudo** (as senhas nunca ficam no repo);
2. **Disk configuration** (só na VM): *best-effort default layout* → disco da VM → `ext4`;
3. conferir o resumo e **Install**.

> ⚠️ No notebook o arquivo apaga o **`/dev/nvme0n1` inteiro**. Se o disco for outro (ou de outro
> tamanho), refaça *Disk configuration* no menu antes de instalar.

Depois do reboot: seguir o **README principal** (`gh auth login` → clonar → `./install.sh`).

## O que está configurado

- **Disco (notebook):** GPT · 1 GiB EFI em `/boot` (FAT32) · 16 GiB swap · resto `ext4` em `/`
  (hoje o EFI está em `/boot/efi`; com o archinstall ele fica em `/boot`, o jeito padrão dele)
- **Boot:** GRUB (UEFI, sem UKI) · kernels `linux` + `linux-lts` · `intel-ucode`
- **Idioma:** `pt_BR.UTF-8` · teclado do console `br-abnt2` · fuso `America/Sao_Paulo` · NTP ligado
- **Pacman:** mirrors do Brasil (os mesmos de hoje) · `multilib` ligado (Steam) · 5 downloads paralelos · cor
- **Rede:** NetworkManager · **áudio:** PipeWire · **bluetooth** ligado
- **Energia:** power-profiles-daemon · **firewall:** ufw
- **Fontes:** noto, noto-emoji, noto-cjk, liberation
- **Perfil:** Minimal, sem tela de login (o `install.sh` instala Hyprland + greetd/ReGreet)
- **Pacotes extras:** git, github-cli, stow, base-devel, linux-headers, nano, openssh
- **Swap:** partição de 16 GiB no notebook; zram na VM

Para atualizar: rode o archinstall, ajuste o menu, use *Save configuration* e substitua o
`user_configuration.json` aqui (apague o `user_credentials.json` que ele gerar: tem senha).
