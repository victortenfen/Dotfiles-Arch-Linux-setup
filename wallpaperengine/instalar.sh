#!/usr/bin/env bash
# Compila e instala o linux-wallpaperengine (o que desenha os wallpapers do
# Wallpaper Engine no Hyprland; quem usa é o comando wengine).
#   instalar.sh           instala; se já estiver instalado e funcionando, não faz nada
#   instalar.sh --force   recompila de qualquer jeito
# Demora alguns minutos e baixa algumas centenas de MB.
set -euo pipefail

AQUI="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
APP="${WENGINE_APP:-$HOME/.local/opt/linux-wallpaperengine}"
BUILD="${WENGINE_BUILD:-${XDG_CACHE_HOME:-$HOME/.cache}/wengine-build}"
PATCH="$AQUI/trailing-commas.patch"   # aceita JSON com vírgula sobrando (Arch Glitch)
REPO=https://github.com/Almamu/linux-wallpaperengine.git
COMMIT=a0ddce586e9ff12e9d31ca6b103f6036cc1b68fe   # versão testada; para atualizar, troque aqui

DEPS=(git cmake base-devel mpv glfw glew freeglut sdl2-compat glm wayland-protocols
      lz4 ffmpeg libpulse libcups at-spi2-core nss nspr libxcomposite libxdamage xorg-xrandr fftw)

VERSAO="$COMMIT $(sha256sum "$PATCH" | cut -d' ' -f1)"

# mesma versão E nenhuma biblioteca faltando (o Arch pode ter trocado o ffmpeg, por exemplo)
funciona() {
  [[ -x "$APP/linux-wallpaperengine" && "$(cat "$APP/VERSAO" 2>/dev/null)" == "$VERSAO" ]] || return 1
  ! LD_LIBRARY_PATH="$APP/lib:$APP" ldd "$APP/linux-wallpaperengine" | grep -q 'not found'
}

if [[ "${1:-}" != --force ]] && funciona; then
  echo "✔ linux-wallpaperengine já está instalado."
  exit 0
fi

mapfile -t faltam < <(pacman -T "${DEPS[@]}" || true)
if [[ ${#faltam[@]} -gt 0 ]]; then
  echo "==> Instalando dependências: ${faltam[*]}"
  sudo pacman -S --needed --noconfirm "${faltam[@]}"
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
NOVO="$APP.novo"
rm -rf "$NOVO"
cmake --install build --prefix "$NOVO" >install.log
(
  cd "$NOVO"
  # ferramentas de teste e headers das bibliotecas: ninguém usa
  rm -rf include share bin api-test bm_* fast*-float ffr-float fft-float function_source \
    glslang glslangValidator psdpng-float qjs qjsc run-test262 spirv-cross spirv-remap \
    st-float testcpp-float tkfc-float tr-float
  strip libcef.so   # 1,4 GB -> 230 MB
  echo "$VERSAO" > VERSAO
)
if LD_LIBRARY_PATH="$NOVO/lib:$NOVO" ldd "$NOVO/linux-wallpaperengine" | grep 'not found'; then
  echo "xx Faltam as bibliotecas acima." >&2; exit 1
fi
rm -rf "$APP"
mv "$NOVO" "$APP"
rm -rf "$BUILD"
echo "✔ linux-wallpaperengine instalado. Falta só o Wallpaper Engine na Steam."
