# Funções do shell que vêm do repo de dotfiles (carregado pelo ~/.bashrc / ~/.zshrc)

# y — abre o yazi; ao sair, o terminal fica na pasta onde você estava no yazi
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

# c (calendar) ou k (khal) — abre o calendário; "c sync" sincroniza agora
function c() { agenda "$@"; }
function k() { agenda "$@"; }
