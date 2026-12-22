# Test the installer in a virtual machine

Goal: install a **clean** Arch in a VM, follow the [README](README.md#fresh-install) and check that
everything comes back the same. That way there are no surprises on the day you reinstall your real
machine.

## 0. Prepare (once)

```bash
bash ~/dotfiles/system/instalar-vm.sh   # installs virt-manager (asks for your password)
```
Then **log out and back in** (or reboot). Get the Arch ISO from <https://archlinux.org/download/>
and check its `sha256sum`.

## 1. Create the VM in virt-manager

Open **Virtual Machine Manager** → **Create a new virtual machine**:

1. **Local install media** → *Browse* → *Browse Local* → pick the `.iso`.
   If it asks about search permissions on the folder, answer **Yes**.
   Operating system: type `Arch Linux` (if it isn't listed, use *Generic Linux*).
2. **Memory:** `4096` MB · **CPUs:** `4`.
3. **Disk:** `40` GB.
4. Name: `arch-test`. Tick **Customize configuration before install** → *Finish*.
5. On the customization screen:
   - **Overview → Firmware:** `UEFI` (so you test the same GRUB setup a real UEFI machine uses).
   - **Video:** model `Virtio`, tick **3D acceleration** (Hyprland needs it).
   - **Display Spice:** *Listen type* = `None`, tick **OpenGL**.
   - *Begin Installation*.

## 2. Install Arch (inside the VM)

On the ISO's black screen:
```bash
loadkeys br-abnt2      # Brazilian keyboard; use your own layout
archinstall --config-url https://raw.githubusercontent.com/victortenfen/archinstall/main/vm.json
```
The menu opens pre-filled; you only need to set the disk and your user. Without the config file, pick
these in `archinstall`:

| Option | Choice |
|---|---|
| Mirrors | your country |
| Disk configuration | *Use a best-effort default partition layout* → the VM's disk → `ext4` (only wipes the **virtual** disk) |
| Bootloader | **Grub** |
| Kernels | `linux` |
| Hostname | `arch-test` |
| User account | a user with **sudo** (superuser) |
| Profile | **Minimal** (Hyprland comes from the dotfiles installer) |
| Audio | Pipewire |
| Network configuration | **NetworkManager** |
| Timezone | yours |

*Install* → *reboot* at the end. If it boots back into the ISO: shut the VM down, go to
**Details → SATA CDROM**, click *Disconnect*, and start it again.

## 3. Save a starting point (well worth it)

With clean Arch installed and the VM **shut down**: right-click the VM → **Clone**.
If the test goes wrong, delete the tested VM and clone again: you're back at the start in a minute,
without reinstalling Arch.

## 4. Follow the README

Log in with the user you created and do **exactly** what [Fresh install](README.md#fresh-install)
says (`git clone` → `./install.sh` → `reboot`).

## 5. Check (tick what worked)

- [ ] `install.sh` finished without a "Pacotes que falharam" (failed packages) list — if there is
      one, write the names down
- [ ] Boot: hidden GRUB, no text (Esc shows the menu with `linux-lts` under *Advanced options*)
- [ ] ReGreet login screen with wallpaper
- [ ] **Hyprland** session with no "Welcome to Hyprland!" in the terminal
- [ ] Waybar looks right (translucent pills, icons, clock)
- [ ] Bar clicks open **and close**: monitor, network, audio, power
- [ ] Translucent kitty, rofi (`SUPER+D`), wallpaper
- [ ] `sudo ufw status` → *active*; `systemctl is-active fstrim.timer paccache.timer cronie`
- [ ] Timeshift opens and asks for a password (polkit agent)

**Normal in a VM** (not a bug): no battery or brightness (empty popups or a warning), the network
shows up as wired (`enp1s0`), sound may not play, there is no Wi-Fi.

## If you log in and land back on the login screen

Hyprland crashed at start, usually because it found no config. Press `Ctrl+Alt+F3`, log in and check
`ls -l ~/.config/hypr`: if it points to a folder that no longer exists (e.g. you cloned into the wrong
folder and moved the repo later), run `./install.sh --no-packages` from the repo's **current** folder.
It removes the broken links and creates them again.

## If there is no wallpaper (only a dark blue background)

The VM has no 3D acceleration: Hyprland still runs (in software), but `hyprpaper` cannot draw.
Shut the VM down and redo step 1.5 (**Video Virtio → 3D acceleration** + **Display Spice → OpenGL**,
*Listen type* `None`).
To confirm inside the VM: `sudo dmesg | grep features` must show `+virgl`. If it shows `-virgl` even
with 3D ticked, open **Video Virtio → XML** and delete `device='virtio-vga'` from the `<model>` line:
it pins the device without 3D and the checkbox is silently ignored.

## If the screen goes black when Hyprland starts

Shut the VM down → **Video Virtio**: untick and re-tick *3D acceleration*, and check **OpenGL** under
Display Spice. If it still happens, press `Ctrl+Alt+F3` in the VM and look at
`~/.cache/hyprland-session.log`.
