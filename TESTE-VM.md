# Testar o instalador numa máquina virtual

Objetivo: instalar um Arch **limpo** numa VM, seguir o README ("Assim que formatar") e conferir
se tudo volta igual. Assim, o dia de formatar o notebook não tem surpresa.

## 0. Preparar (uma vez só)

```bash
bash ~/dotfiles/system/instalar-vm.sh   # instala o virt-manager (pede a senha)
```
Depois **saia e entre de novo** na sessão (ou reinicie). Imagem do Arch: baixe em
<https://archlinux.org/download/> e confira o `sha256sum` (já existe uma em `~/Downloads/iso/`).

## 1. Criar a VM no virt-manager

Abra **Gerenciador de Máquinas Virtuais** (rofi) → botão **Criar nova VM**:

1. **Mídia de instalação local** → *Procurar* → *Procurar localmente* → escolha a `.iso`.
   Se ele perguntar sobre permissão de pesquisa na pasta, responda **Sim**.
   Sistema operacional: digite `Arch Linux` (se não achar, use *Generic Linux*).
2. **Memória:** `4096` MB · **CPUs:** `4`.
3. **Disco:** `40` GB.
4. Nome: `arch-teste`. Marque **Personalizar configuração antes de instalar** → *Concluir*.
5. Na tela de personalização:
   - **Visão geral → Firmware:** `UEFI` (o notebook usa UEFI; sem isso o GRUB testado seria outro).
   - **Vídeo:** modelo `Virtio` e marque **Aceleração 3D** (o Hyprland precisa).
   - **Tela Spice:** *Tipo de escuta* = `Nenhum`, marque **OpenGL**.
   - *Iniciar instalação*.

## 2. Instalar o Arch (dentro da VM)

Na tela preta da ISO:
```bash
loadkeys br-abnt2      # teclado brasileiro
archinstall
```
Atalho: com o arquivo `archinstall/user_configuration-vm.json` na VM, rode
`archinstall --config user_configuration-vm.json` e o menu já vem preenchido
(falta só o disco e o usuário). Sem ele, as escolhas no `archinstall` são:

| Opção | Escolha |
|---|---|
| Mirrors | Brazil |
| Disk configuration | *Use a best-effort default partition layout* → disco da VM → `ext4` (só apaga o disco **virtual**) |
| Bootloader | **Grub** |
| Kernels | `linux` |
| Hostname | `arch-teste` |
| User account | um usuário com **sudo** (superuser) |
| Profile | **Minimal** (o Hyprland vem do instalador dos dotfiles) |
| Audio | Pipewire |
| Network configuration | **NetworkManager** |
| Timezone | America/Sao_Paulo |

*Install* → no fim, *reboot*. Se voltar para a ISO: desligue a VM, em **Detalhes → SATA CDROM**
clique em *Desconectar*, e ligue de novo.

## 3. Guardar um "ponto de partida" (vale muito a pena)

Com o Arch limpo instalado e a VM **desligada**: clique com o botão direito na VM → **Clonar**.
Se o teste der errado, apague a VM testada e clone de novo: você recomeça em 1 minuto,
sem reinstalar o Arch.

## 4. Seguir o README

Entre com o usuário criado e faça **exatamente** o que está em "Assim que formatar em Arch Linux".
No `gh auth login`, escolha *Login with a web browser*: ele mostra um código e um link; abra o link
**no navegador do notebook** e digite o código.

## 5. Conferir (marque o que funcionou)

- [ ] `install.sh` terminou sem a lista "Pacotes que falharam" (se houver, anote os nomes)
- [ ] Boot: GRUB escondido, sem texto (Esc mostra o menu com `linux-lts` em *Opções avançadas*)
- [ ] Tela de login ReGreet com wallpaper
- [ ] Sessão **Hyprland** sem "Welcome to Hyprland!" no terminal
- [ ] Waybar igual à do notebook (cápsulas translúcidas, ícones, relógio)
- [ ] Cliques da barra abrem **e fecham**: monitor, rede, áudio, energia
- [ ] kitty translúcido, rofi (`SUPER+D`), wallpaper
- [ ] `sudo ufw status` → *active*; `systemctl is-active fstrim.timer paccache.timer cronie`
- [ ] Timeshift abre pedindo senha (agente polkit)

**Normal numa VM** (não é erro): sem bateria e sem brilho (janelas vazias ou com aviso),
rede aparece como cabo (`enp1s0`), som pode não sair, Wi-Fi não existe.

## Se a tela ficar preta ao entrar no Hyprland

Desligue a VM → **Vídeo Virtio**: desmarque e marque de novo *Aceleração 3D*, confira o
**OpenGL** na Tela Spice. Se continuar, `Ctrl+Alt+F3` na VM e veja `~/.cache/hyprland-session.log`.
