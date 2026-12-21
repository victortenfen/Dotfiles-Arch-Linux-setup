# dotfiles

Minhas configs do Arch Linux (Hyprland + Waybar + Kitty + Rofi) com instalador automático.

## Assim que formatar em Arch Linux

> Para instalar o Arch em si mais rápido, use a config pronta do archinstall: veja [`archinstall/`](archinstall/README.md).

Com o Arch recém-instalado (internet funcionando, usuário criado, **GRUB** como bootloader):

```bash
# 1. git e GitHub CLI (o repositório é privado: precisa de login para clonar)
sudo pacman -S --needed git github-cli
gh auth login                      # login pelo navegador

# 2. baixar os dotfiles
gh repo clone victortenfen/dotfiles ~/dotfiles
cd ~/dotfiles

# 3. instalar TUDO (sem --no-packages: só assim o login e o boot são configurados)
./install.sh

# 4. reiniciar: login, boot silencioso e sessão do Hyprland só valem depois do reboot
reboot
```

O instalador:
- atualiza o sistema e instala os pacotes de `packages/pacman.txt` e `packages/aur.txt`
  (instalando o `yay` se precisar);
- faz backup de configs antigas em `~/.dotfiles-backup/` e cria os links das configs em `~/.config`
  (e o tema `Waybar-Popup` em `~/.local/share/themes`);
- **escopo de sistema** (pede `sudo`, fora da pasta pessoal):
  - tela de login **ReGreet** com wallpaper (`greeter/instalar.sh` → `/etc/greetd/`);
  - sessão **Hyprland silenciosa**, sem texto no TTY (`system/silenciar-login-hyprland.sh` →
    `/usr/local/bin/hyprland-session`, `/usr/share/wayland-sessions/`, `NoExtract` no `/etc/pacman.conf`);
  - **GRUB escondido** e kernel sem mensagens (`system/grub-quiet` + hook do pacman);
  - ativa NetworkManager, bluetooth e greetd;
  - **manutenção e segurança:** TRIM semanal do SSD (`fstrim.timer`), limpeza do cache de pacotes
    (`paccache.timer`), firewall `ufw` (bloqueia entrada, libera saída) e kernel reserva `linux-lts`
    (Esc no boot → Opções avançadas).

> ⚠️ `./install.sh --no-packages` **só** refaz os links: não mexe no login nem no boot.
> Para reaplicar só a parte de sistema depois:
> `sudo bash ~/dotfiles/greeter/instalar.sh && sudo bash ~/dotfiles/system/silenciar-login-hyprland.sh && sudo /usr/local/bin/grub-quiet`

Depois do reboot, confira: tela de login com wallpaper → sessão **Hyprland** → Waybar, som, brilho.
Fica de fora do git (restaurar à mão): perfil do Firefox (use o Firefox Sync) e o vault do Obsidian.

> 🧪 Antes de formatar de verdade, teste tudo numa máquina virtual: veja [TESTE-VM.md](TESTE-VM.md).

## Se o sistema quebrar

Vá do caso mais leve ao mais grave. Os snapshots do **Timeshift** são "fotos" diárias do sistema
(programas e configurações). Eles **não** incluem a pasta pessoal: voltar o sistema não apaga seus arquivos.

**1. O sistema abre, mas algo quebrou** (ex.: app parou depois de atualizar)
Abra o Timeshift → escolha um snapshot de antes do problema → **Restaurar** → reinicie.

**2. O Hyprland ou a tela de login não abrem**
`Ctrl+Alt+F3` (terminal de texto), entre com usuário e senha e rode:
```bash
sudo timeshift --list        # mostra os snapshots numerados
sudo timeshift --restore     # escolha o número; ele reinicia no fim
```

**3. O notebook nem chega ao login** (ex.: kernel quebrou)
Aperte **Esc** ao ligar → *Opções avançadas para Arch Linux* (ou *Advanced options for Arch Linux*) → escolha o **`linux-lts`** (kernel reserva).
Com o sistema aberto, siga o passo 1 ou 2.

**4. Login gráfico quebrado e sem snapshot bom**
`Ctrl+Alt+F3`, entre, e volte o login para o modo texto (tuigreet):
```bash
sudo cp ~/dotfiles/system/greetd-tuigreet-fallback.toml /etc/greetd/config.toml
reboot
```

**4b. Ligou e caiu no login de texto (`archlinux login:`) em vez do ReGreet**
O greetd foi desativado (em 20/12/2026 foi a remoção do `sysc-greet-sway`, que roda
`systemctl disable greetd` ao sair). Entre ali mesmo com usuário e senha e rode:
```bash
sudo systemctl enable greetd && reboot
```
Para não acontecer de novo, o `greeter/instalar.sh` instala o hook `greetd-guard`: depois de
qualquer `pacman`/`yay`, se nenhum login gráfico estiver ativado, ele reativa o greetd sozinho.

**5. Nada abre** → dar boot pelo pendrive do Arch, montar o disco e restaurar por lá (ou formatar e
seguir "Assim que formatar" acima: configs e programas voltam pelo `install.sh`).

**Antes de mexer em algo arriscado**, tire uma foto manual:
```bash
sudo timeshift --create --comments "antes de mexer no X"
```

Diagnóstico rápido:
```bash
systemctl --failed           # serviços com problema
journalctl -b -p 3           # erros do boot atual
journalctl -b -1 -p 3        # erros do boot anterior (o que quebrou)
```

## Dia a dia (um comando só)

| Comando | O que faz |
|---|---|
| `dot save` | Salva tudo e envia pro GitHub (aceita mensagem: `dot save "mudei a waybar"`) |
| `dot add obsidian` | Instala um programa **e** coloca ele na lista do instalador |
| `dot pkgs` | Mostra programas que você instalou e ainda não estão na lista |
| `dot sync` | Baixa as mudanças do GitHub e reaplica os links |
| `dot link` | Refaz os links das configs |

Como funciona: os arquivos de `~/.config/...` são **links** para dentro desta pasta. Editou a
Waybar? Você já editou o arquivo do repo. Só falta o `dot save`.

## Primeira vez (publicar no GitHub)

```bash
cd ~/dotfiles
git init -b main
gh auth login                                   # login pelo navegador
gh repo create dotfiles --private --source=. --push
```

Depois, instalar o dot nesta máquina: `./install.sh --no-packages`

## Estrutura

```
install.sh            instalador
packages/pacman.txt   programas dos repositórios oficiais
packages/aur.txt      programas do AUR
hypr/ waybar/ ...     cada pasta espelha o seu $HOME (ex.: waybar/.config/waybar/style.css)
bin/.local/bin/dot    o comando `dot`
dconf/settings.ini    configs do GTK/Dolphin (gerado pelo `dot save`)
greeter/              tela de login ReGreet (configs, wallpaper e instalar.sh)
system/               arquivos de sistema: sessão silenciosa, grub-quiet, greetd
pacman/               makepkg.conf do usuário (AUR sem pacotes -debug)
```

Para versionar uma config nova (ex.: kitty): crie `kitty/.config/kitty/kitty.conf`, adicione
`kitty` na lista `STOW_PKGS` do `install.sh` e rode `dot link`.

## Não vai pro GitHub (de propósito)

Perfil do Firefox (senhas e cookies!), cache do Obsidian, `pulse/cookie`. Use o **Firefox Sync**
para o navegador. As suas notas do Obsidian: use um repositório separado (ou Obsidian Sync).
