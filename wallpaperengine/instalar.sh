#!/usr/bin/env bash
# Instala o linux-wallpaperengine (o que desenha os wallpapers do Wallpaper
# Engine no Hyprland; quem usa é o comando wengine).
# Primeiro tenta baixar o pacote pronto (Release do GitHub, feito pelo
# empacotar.sh); se não existir ou não servir nesta máquina, compila.
#   instalar.sh           instala; se já estiver instalado e funcionando, não faz nada
#   instalar.sh --force   compila de qualquer jeito (uns 10 minutos num PC bom)
set -euo pipefail

AQUI="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
APP="${WENGINE_APP:-$HOME/.local/opt/linux-wallpaperengine}"
BUILD="${WENGINE_BUILD:-${XDG_CACHE_HOME:-$HOME/.cache}/wengine-build}"
PATCH="$AQUI/trailing-commas.patch"   # aceita JSON com vírgula sobrando (Arch Glitch)
REPO=https://github.com/Almamu/linux-wallpaperengine.git
COMMIT=a0ddce586e9ff12e9d31ca6b103f6036cc1b68fe   # versão testada; para atualizar, troque aqui

DEPS=(git cmake base-devel mpv glfw glew freeglut sdl2-compat glm wayland-protocols
      lz4 ffmpeg libpulse libcups at-spi2-core nss nspr libxcomposite libxdamage xorg-xrandr fftw)

PACOTE_URL="https://github.com/victortenfen/dotfiles/releases/download/wengine-${COMMIT:0:7}/linux-wallpaperengine-x86_64.tar.zst"
PACOTE_SHA="$AQUI/pacote.sha256"   # gravado pelo empacotar.sh
NOVO="$APP.novo"

VERSAO="$COMMIT $(sha256sum "$PATCH" | cut -d' ' -f1)"

# mesma versão, nenhuma biblioteca faltando (o Arch pode ter trocado o ffmpeg,
# por exemplo) e o programa consegue ao menos iniciar
funciona() {
  local d="$1"
  [[ -x "$d/linux-wallpaperengine" && "$(cat "$d/VERSAO" 2>/dev/null)" == "$VERSAO" ]] || return 1
  ! LD_LIBRARY_PATH="$d/lib:$d" ldd "$d/linux-wallpaperengine" | grep 'not found' || return 1
  (cd "$d" && LD_LIBRARY_PATH="$d/lib:$d" ./linux-wallpaperengine --help >/dev/null 2>&1)
}

# põe a pasta nova no lugar da atual
trocar() { rm -rf "$APP"; mv "$NOVO" "$APP"; }

baixar_pronto() {
  [[ -s "$PACOTE_SHA" && "$(uname -m)" == x86_64 ]] || return 1
  echo "==> Baixando o pacote pronto..."
  local arq; arq="$(mktemp -d)/pacote.tar.zst"
  if curl -fL --retry 2 --progress-bar "$PACOTE_URL" -o "$arq" \
    && echo "$(cat "$PACOTE_SHA")  $arq" | sha256sum -c --quiet; then
    rm -rf "$NOVO"; mkdir -p "$NOVO"
    if tar --zstd -xf "$arq" -C "$NOVO" && funciona "$NOVO"; then
      rm -rf "$(dirname "$arq")"; trocar; return 0
    fi
  fi
  rm -rf "$(dirname "$arq")" "$NOVO"
  echo "!!  O pacote pronto não serviu; vou compilar."
  return 1
}

if [[ "${1:-}" != --force ]] && funciona "$APP"; then
  echo "✔ linux-wallpaperengine já está instalado."
  exit 0
fi

mapfile -t faltam < <(pacman -T "${DEPS[@]}" || true)
if [[ ${#faltam[@]} -gt 0 ]]; then
  echo "==> Instalando dependências: ${faltam[*]}"
  sudo pacman -S --needed --noconfirm "${faltam[@]}"
fi

if [[ "${1:-}" != --force ]] && baixar_pronto; then
  echo "✔ linux-wallpaperengine instalado (pacote pronto). Falta só o Wallpaper Engine na Steam."
  exit 0
fi

echo "==> Baixando o código..."
mkdir -p "$BUILD/src"
cd "$BUILD/src"
[[ -d .git ]] || git init -q
git fetch -q --depth 1 "$REPO" "$COMMIT"
git checkout -q -f FETCH_HEAD
git clean -fdq
git submodule update --init --recursive --depth 1 --jobs 8 --force >/dev/null
git apply "$PATCH"

echo "==> Preparando (baixa o Chromium embutido)..."
cd "$BUILD"
cmake -B build -S src -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$APP" -Wno-dev \
  -DCMAKE_CXX_FLAGS="-ffat-lto-objects -Wno-builtin-macro-redefined" \
  -DCMAKE_C_FLAGS="-Wno-builtin-macro-redefined" >configure.log 2>&1 \
  || { tail -20 configure.log; echo "xx Falhou ao preparar. Log: $BUILD/configure.log" >&2; exit 1; }

n=$(( $(nproc) > 3 ? $(nproc) - 2 : 1 ))   # deixa 2 núcleos livres para o PC não travar
echo "==> Compilando com $n núcleos (alguns minutos)..."
nice cmake --build build -j"$n" >build.log 2>&1 \
  || { grep -m10 -E 'error|erro' build.log; echo "xx Falhou ao compilar. Log: $BUILD/build.log" >&2; exit 1; }

# instala numa pasta nova e só troca no fim: se algo falhar, a versão atual continua
echo "==> Instalando em $APP..."
rm -rf "$NOVO"
cmake --install build --prefix "$NOVO" >install.log
(
  cd "$NOVO"
  # ferramentas de teste e headers das bibliotecas: ninguém usa
  rm -rf include share bin api-test bm_* fast*-float ffr-float fft-float function_source \
    glslang glslangValidator psdpng-float qjs qjsc run-test262 spirv-cross spirv-remap \
    st-float testcpp-float tkfc-float tr-float lib/*.a lib/cmake lib/pkgconfig
  strip libcef.so   # 1,4 GB -> 230 MB
  echo "$VERSAO" > VERSAO
  # licenças de tudo que vai junto (o empacotar.sh redistribui)
  mkdir -p licencas
  while IFS= read -r f; do
    cp "$f" "licencas/$(realpath --relative-to="$BUILD" "$f" | sed 's|^src/src/External/||; s|/|_|g')"
  done < <(find "$BUILD/src" "$BUILD"/build/cef/*/ -maxdepth 4 -type f \
             \( -iname 'LICENSE*' -o -iname 'COPYING*' -o -iname 'CREDITS*' \))
)
funciona "$NOVO" || { echo "xx O programa compilado não inicia." >&2; exit 1; }
trocar
rm -rf "$BUILD"
echo "✔ linux-wallpaperengine instalado. Falta só o Wallpaper Engine na Steam."
