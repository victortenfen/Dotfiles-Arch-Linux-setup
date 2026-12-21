# archinstall

The archinstall config lives in its own **public** repo, so the Arch ISO can fetch it directly:
<https://github.com/victortenfen/archinstall>

```bash
# my laptop layout (wipes /dev/nvme0n1!)
archinstall --config-url https://raw.githubusercontent.com/victortenfen/archinstall/main/notebook.json
# any machine / VM (you pick the disk in the menu)
archinstall --config-url https://raw.githubusercontent.com/victortenfen/archinstall/main/vm.json
```
