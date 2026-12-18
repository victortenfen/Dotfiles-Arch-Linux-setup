# dotfiles

Minhas configs do Arch Linux (Hyprland + Waybar + Kitty + Rofi) com instalador automático.

## Assim que formatar em Arch Linux

Com o Arch recém-instalado (internet funcionando, usuário criado):

```bash
sudo pacman -S --needed git
git clone https://github.com/SEU_USUARIO/dotfiles ~/dotfiles
cd ~/dotfiles
./install.sh
```

O instalador atualiza o sistema, instala os pacotes de `packages/pacman.txt` e `packages/aur.txt`
(instalando o `yay` se precisar), faz backup de configs antigas em `~/.dotfiles-backup/` e cria
os links das configs em `~/.config`. No fim, abra um terminal novo.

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
```

Para versionar uma config nova (ex.: kitty): crie `kitty/.config/kitty/kitty.conf`, adicione
`kitty` na lista `STOW_PKGS` do `install.sh` e rode `dot link`.

## Não vai pro GitHub (de propósito)

Perfil do Firefox (senhas e cookies!), cache do Obsidian, `pulse/cookie`. Use o **Firefox Sync**
para o navegador. As suas notas do Obsidian: use um repositório separado (ou Obsidian Sync).
