#!/usr/bin/env bash
# Publica o linux-wallpaperengine já compilado neste PC como Release do GitHub,
# para outras máquinas instalarem sem compilar. Precisa do gh logado.
#   empacotar.sh             empacota e publica
#   empacotar.sh --so-pacote só gera o arquivo, sem publicar
# Depois rode 'dot save': o pacote.sha256 precisa ir para o repositório.
# Se uma atualização do Arch quebrar o pacote: instalar.sh --force, e então este.
set -euo pipefail

AQUI="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
APP="$HOME/.local/opt/linux-wallpaperengine"
REPO=victortenfen/dotfiles
SAIDA="${XDG_CACHE_HOME:-$HOME/.cache}/wengine-pacote"
ARQ="$SAIDA/linux-wallpaperengine-x86_64.tar.zst"

[[ -x "$APP/linux-wallpaperengine" ]] || { echo "Rode antes: $AQUI/instalar.sh" >&2; exit 1; }
[[ -n "$(ls "$APP/licencas" 2>/dev/null)" ]] || { echo "Faltam as licenças. Rode: $AQUI/instalar.sh --force" >&2; exit 1; }
read -r COMMIT _ < "$APP/VERSAO"
TAG="wengine-${COMMIT:0:7}"

rm -rf "$SAIDA"; mkdir -p "$SAIDA/app"
cp -a "$APP/." "$SAIDA/app/"
rm -rf "$SAIDA"/app/lib/{*.a,cmake,pkgconfig}
# o compilador grava caminhos da sua pasta pessoal nas mensagens de erro: mascara
# com o mesmo número de letras, para não deslocar nada dentro do programa
python3 -I - "$SAIDA/app" "$HOME" <<'PY'
import pathlib, sys
casa = sys.argv[2].encode()
mascara = b"/home/" + b"x" * (len(casa) - 6)
assert casa.startswith(b"/home/") and len(mascara) == len(casa)
for f in pathlib.Path(sys.argv[1]).rglob("*"):
    if f.is_file() and not f.is_symlink():
        d = f.read_bytes()
        if casa in d:
            f.write_bytes(d.replace(casa, mascara))
            print("caminhos mascarados em", f.name)
PY
if grep -rqF "$HOME" "$SAIDA/app"; then echo "xx Ainda há caminho pessoal no pacote." >&2; exit 1; fi

echo "==> Compactando..."
tar -C "$SAIDA/app" --owner=0 --group=0 --numeric-owner -cf - . | zstd -q -T0 -15 -o "$ARQ"
sha256sum "$ARQ" | cut -d' ' -f1 > "$SAIDA/pacote.sha256"
rm -rf "$SAIDA/app"
ls -lh "$ARQ"
[[ "${1:-}" == --so-pacote ]] && exit 0

cat > "$SAIDA/notas.md" <<NOTAS
Unofficial prebuilt [linux-wallpaperengine](https://github.com/Almamu/linux-wallpaperengine) for Arch Linux x86_64, used by \`wallpaperengine/instalar.sh\` in this repo. Not affiliated with the project or with Wallpaper Engine. No wallpapers or Steam files included.

- **License:** GPL-3.0 (component licenses in \`licencas/\` inside the package)
- **Source:** https://github.com/Almamu/linux-wallpaperengine/tree/$COMMIT (with its submodules), modified by the attached \`trailing-commas.patch\`
- **Build script:** \`wallpaperengine/instalar.sh\` in this repo
- **Bundled CEF/Chromium:** https://cef-builds.spotifycdn.com/index.html (135.0.17)
- **SHA-256:** \`$(cat "$SAIDA/pacote.sha256")\`

Built against current Arch libraries; a later system update may require rebuilding.
NOTAS
if gh release view "$TAG" -R "$REPO" >/dev/null 2>&1; then
  gh release upload "$TAG" -R "$REPO" --clobber "$ARQ" "$AQUI/trailing-commas.patch"
  gh release edit "$TAG" -R "$REPO" --notes-file "$SAIDA/notas.md"
else
  gh release create "$TAG" -R "$REPO" --title "linux-wallpaperengine ${COMMIT:0:7} (Arch x86_64)" \
    --notes-file "$SAIDA/notas.md" "$ARQ" "$AQUI/trailing-commas.patch"
fi
cp "$SAIDA/pacote.sha256" "$AQUI/pacote.sha256"
rm -rf "$SAIDA"
echo "✔ Publicado. Agora rode: dot save"
