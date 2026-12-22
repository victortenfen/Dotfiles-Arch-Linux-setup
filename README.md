# dotfiles

My Arch Linux setup — **Hyprland + Waybar + Kitty + Rofi**, a ReGreet login screen, a silent boot,
and a one-command installer that takes a fresh Arch install to the full desktop.

Feel free to use it, fork it, or steal bits of it.

> **Heads up**
> - Built for **Arch Linux** with **GRUB** on an Intel laptop (Iris Xe). Other hardware should work,
>   but check `packages/pacman.txt` for drivers first.
> - The installer changes **system files** too (login screen, boot, firewall), not just `~/.config`.
>   Read [What the installer does](#what-the-installer-does) before running it.
> - Script output and comments are in Brazilian Portuguese; the commands are the same for everyone.
> - Want to keep your own changes? **Fork** first and clone your fork — `dot save` pushes to whatever
>   repo you cloned.

## Fresh install

### 1. Install Arch (optional shortcut)

My `archinstall` config lives in its own public repo, so the Arch ISO can fetch it directly:
**[victortenfen/archinstall](https://github.com/victortenfen/archinstall)**.

```bash
loadkeys br-abnt2   # or your keyboard layout
archinstall --config-url https://raw.githubusercontent.com/victortenfen/archinstall/main/vm.json
```

`vm.json` lets you pick the disk in the menu. (`notebook.json` wipes `/dev/nvme0n1` with my exact
layout — only use it if that is what you want.) You still create your user in the menu; no passwords
are stored anywhere. Any Arch install works, as long as you have **GRUB**, a user with `sudo` and
internet.

### 2. Install the dotfiles

After rebooting into the new system:

```bash
sudo pacman -S --needed git
cd                # go to your home folder (the repo must end up in ~/dotfiles)
git clone https://github.com/victortenfen/dotfiles
cd dotfiles
./install.sh      # full install: packages + configs + system setup
reboot            # login screen, silent boot and the Hyprland session apply after a reboot
```

> On a Brazilian ABNT2 keyboard `~` is a dead key (it waits to become `ã`): press `~` then **space**.
> That's why the commands above avoid typing it.

After the reboot you should land on the ReGreet login screen → **Hyprland** session → Waybar, sound,
brightness, all working.

> 🧪 Want to try it safely first? Test everything in a virtual machine: [TESTE-VM.md](TESTE-VM.md)
> (in Portuguese).

## What the installer does

`./install.sh`:

- updates the system and installs everything in `packages/pacman.txt` and `packages/aur.txt`
  (installing `yay` if needed);
- backs up any existing configs to `~/.dotfiles-backup/` and **symlinks** the configs into
  `~/.config` with GNU Stow (plus the `Waybar-Popup` GTK theme in `~/.local/share/themes`);
- installs **linux-wallpaperengine** in `~/.local/opt` for animated wallpapers: downloads the prebuilt
  package from this repo's Releases (~114 MB) and only compiles it (10+ minutes) if that fails;
- **system-wide changes** (asks for `sudo`):
  - **ReGreet** login screen with wallpaper (`greeter/instalar.sh` → `/etc/greetd/`), plus a pacman
    hook (`greetd-guard`) that re-enables greetd if some package ever disables it;
  - a **silent Hyprland session** with no text on the TTY (`system/silenciar-login-hyprland.sh` →
    `/usr/local/bin/hyprland-session`, `/usr/share/wayland-sessions/`, `NoExtract` in `/etc/pacman.conf`);
  - **hidden GRUB menu** and a quiet kernel (`system/grub-quiet` + a pacman hook);
  - enables NetworkManager, bluetooth, greetd, cron (for Timeshift snapshots) and libvirt;
  - **maintenance & security:** weekly SSD TRIM (`fstrim.timer`), package cache cleanup
    (`paccache.timer`), `ufw` firewall (deny incoming, allow outgoing) and a fallback `linux-lts`
    kernel (press Esc at boot → Advanced options).

`./install.sh --no-packages` **only** redoes the symlinks — it does not touch the login screen or
boot. To re-apply just the system part later:

```bash
sudo bash ~/dotfiles/greeter/instalar.sh
sudo bash ~/dotfiles/system/silenciar-login-hyprland.sh
sudo /usr/local/bin/grub-quiet
```

Not included on purpose: browser profiles (passwords and cookies — use Firefox Sync), Obsidian vaults
and caches, `pulse/cookie`.

## Daily use: the `dot` command

| Command | What it does |
|---|---|
| `dot save` | Commits everything and pushes to GitHub (optional message: `dot save "tweak waybar"`) |
| `dot add <pkg>` | Installs a package **and** adds it to the installer's list |
| `dot pkgs` | Lists packages you installed that aren't in the list yet |
| `dot sync` | Pulls changes from GitHub and re-applies the symlinks |
| `dot link` | Redoes the symlinks |
| `dot status` | Shows what changed |

Cloning and `dot sync` need no login (the repo is public). Only **pushing** (`dot save`) needs
write access to the repo you cloned: run `gh auth login` once on that machine.

Files under `~/.config/...` are **symlinks** into this repo, so editing your Waybar config *is*
editing the repo. Just `dot save` afterwards.

To track a new app (e.g. foo): create `foo/.config/foo/foo.conf`, add `foo` to `STOW_PKGS` in
`install.sh`, and run `dot link`.

## Wallpapers

The picture button in Waybar (or the `wengine` command) opens one menu with both kinds:

- **Images:** drop png/jpg/webp/jxl files in `~/dotfiles/wallpapers`. They are shown by hyprpaper.
  `dot save` uploads that folder too, so keep private pictures out of it.
- **Animated:** wallpapers from [Wallpaper Engine](https://store.steampowered.com/app/431960/) (paid,
  on Steam). Install it, subscribe to wallpapers in the Workshop, and they appear in the menu. You
  don't need to keep it open.

| Command | What it does |
|---|---|
| `wengine` | Opens the menu (same as clicking the button) |
| `wengine <name>` | Applies a wallpaper by name, part of it, or Workshop id |
| `wengine off` | Turns the animated one off (same as right-clicking the button) |
| `wengine list` / `wengine log` | Lists everything / shows the log if something doesn't open |

The login screen follows the current wallpaper; for animated ones it shows a still frame. If yours was
installed before this existed, run `greeter-wall --liberar` once (asks for the password).

Animated wallpapers run muted at 30 fps. On a weak PC try `WENGINE_FPS=15 wengine`; for sound,
`WENGINE_SOM=1 wengine`. Both only last until the next login.

If they stop opening after a system update, run `~/dotfiles/wallpaperengine/instalar.sh`. To publish
a fresh prebuilt package (needs write access to the repo): `instalar.sh --force`, then
`empacotar.sh`, both in `wallpaperengine/`, then `dot save`.

## Layout

```
install.sh            the installer
packages/pacman.txt   packages from the official repos
packages/aur.txt      packages from the AUR
hypr/ waybar/ ...     each folder mirrors $HOME (e.g. waybar/.config/waybar/style.css)
bin/.local/bin/dot    the `dot` command (plus `wall` / `greeter-wall` wallpaper helpers)
dconf/settings.ini    GTK / Dolphin settings (generated by `dot save`)
greeter/              ReGreet login screen: configs, wallpaper and instalar.sh
system/               system files: silent session, grub-quiet, greetd fallback
pacman/               user makepkg.conf (AUR builds without -debug packages)
shell/                shell functions (`y` opens yazi and cds to where you left it)
wallpapers/           wallpapers used by hyprpaper / hyprlock (drop images here, they show up in the menu)
wallpaperengine/      installs linux-wallpaperengine (prebuilt from Releases, or builds it); empacotar.sh publishes it
```

## When something breaks

Go from the mildest case to the worst. **Timeshift** snapshots are daily "photos" of the system
(programs and settings). They do **not** include your home folder: restoring never deletes your files.

**1. The system boots but something broke** (e.g. an app after an update)
Open Timeshift → pick a snapshot from before the problem → **Restore** → reboot.

**2. Hyprland or the login screen won't start**
Press `Ctrl+Alt+F3` (text console), log in and run:
```bash
sudo timeshift --list        # numbered list of snapshots
sudo timeshift --restore     # pick a number; it reboots at the end
```

**3. It doesn't even reach the login screen** (e.g. a broken kernel)
Press **Esc** at power-on → *Advanced options for Arch Linux* → pick **`linux-lts`** (fallback kernel).
Once you're in, follow step 1 or 2.

**4. Graphical login broken and no good snapshot**
`Ctrl+Alt+F3`, log in, and switch the login back to text mode (tuigreet):
```bash
sudo cp ~/dotfiles/system/greetd-tuigreet-fallback.toml /etc/greetd/config.toml
reboot
```

**4b. Booted into the text login (`archlinux login:`) instead of ReGreet**
greetd got disabled (some greeter packages run `systemctl disable greetd` when removed). Log in right
there and run:
```bash
sudo systemctl enable greetd && reboot
```
The `greetd-guard` hook installed by `greeter/instalar.sh` prevents this: after any `pacman`/`yay`
run, if no graphical login is enabled, it re-enables greetd.

**5. Nothing works** → boot the Arch USB, mount the disk and fix it from there — or reinstall and
follow [Fresh install](#fresh-install): configs and programs come back with `install.sh`.

**Before doing something risky**, take a manual snapshot:
```bash
sudo timeshift --create --comments "before messing with X"
```

Quick diagnostics:
```bash
systemctl --failed           # failed services
journalctl -b -p 3           # errors from the current boot
journalctl -b -1 -p 3        # errors from the previous boot (the one that broke)
```
