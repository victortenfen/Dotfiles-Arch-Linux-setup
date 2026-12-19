#!/usr/bin/env bash
# Funções comuns dos menus da Waybar (rofi translúcido, mesmo estilo do resto)

# Janela no canto superior direito, logo abaixo da barra
POPUP_THEME='
window { location: 3; anchor: 3; x-offset: -10px; y-offset: 52px; width: 380px; }
mainbox { children: [ message, listview ]; }
message { padding: 10px 14px; background-color: @bg-alt; border-radius: 12px; }
textbox { text-color: @fg; }
listview { lines: 10; }
'

# Escapa & < > para o texto da mensagem (que aceita markup)
esc() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'; }

# Clicar de novo no módulo fecha o menu
close_if_open() { if pgrep -x rofi >/dev/null 2>&1; then pkill -x rofi; exit 0; fi; }

# pick "mensagem" "opção 1" "opção 2" ...  -> imprime o ÍNDICE escolhido (vazio/erro se Esc)
pick() {
  local msg="$1"; shift
  printf '%s\n' "$@" | rofi -dmenu -i -no-custom -format i -mesg "$msg" -theme-str "$POPUP_THEME"
}

notify() { command -v notify-send >/dev/null 2>&1 && notify-send -a "$1" "$2" "${3:-}" || true; }
