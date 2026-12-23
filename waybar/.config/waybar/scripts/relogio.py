#!/usr/bin/env python3
# Cronômetro e temporizador do clique no relógio da Waybar.
# GTK4 para usar o mesmo tema do aplicativo de som (GTK_THEME=Waybar-Popup, definido no relogio.sh).
# Fechar a janela só esconde se algo estiver contando; sem nada contando, o programa encerra.
import signal
import subprocess
import time

import gi
gi.require_version("Gtk", "4.0")
gi.require_version("Gdk", "4.0")
from gi.repository import Gdk, GLib, Gtk

GLib.set_prgname("waybar-relogio")  # classe da janela, usada na regra do Hyprland

CSS = b"""
.tempo { font-family: "JetBrainsMono Nerd Font"; font-size: 44px; font-weight: 600; }
.voltas { font-family: "JetBrainsMono Nerd Font"; font-size: 13px; }
.pagina { padding: 18px 16px 16px 16px; }
"""


def agora():
    # continua contando com o notebook suspenso
    return time.clock_gettime(time.CLOCK_BOOTTIME)


def hms(s):
    s = int(s)
    return f"{s // 3600:02d}:{s % 3600 // 60:02d}:{s % 60:02d}"


def decimos(s):
    return f"{hms(s)}.{int(s * 10) % 10}"


def botao(texto, acao):
    b = Gtk.Button(label=texto)
    b.connect("clicked", lambda *_: acao())
    return b


def linha(*widgets):
    c = Gtk.Box(spacing=8, homogeneous=True)
    for w in widgets:
        w.set_hexpand(True)
        c.append(w)
    return c


def rotulo(classe, texto=""):
    r = Gtk.Label(label=texto)
    r.add_css_class(classe)
    return r


class Pagina(Gtk.Box):
    def __init__(self):
        super().__init__(orientation=Gtk.Orientation.VERTICAL, spacing=16)
        self.add_css_class("pagina")


class Cronometro(Pagina):
    def __init__(self):
        super().__init__()
        self.inicio = None
        self.somado = 0.0
        self.voltas = []
        self.tempo = rotulo("tempo")
        self.principal = botao("Iniciar", self.alternar)
        self.volta = botao("Volta", self.marcar)
        self.zero = botao("Zerar", self.zerar)
        self.lista = rotulo("voltas")
        self.lista.set_valign(Gtk.Align.START)
        rolagem = Gtk.ScrolledWindow(hscrollbar_policy=Gtk.PolicyType.NEVER, vexpand=True)
        rolagem.set_child(self.lista)
        self.append(self.tempo)
        self.append(linha(self.principal, self.volta, self.zero))
        self.append(rolagem)
        self.atualizar()

    @property
    def contando(self):
        return self.inicio is not None

    def total(self):
        return self.somado + (agora() - self.inicio if self.contando else 0)

    def alternar(self):
        if self.contando:
            self.somado = self.total()
            self.inicio = None
        else:
            self.inicio = agora()
        self.atualizar()

    def marcar(self):
        if not self.contando:
            return
        self.voltas.append(self.total())
        textos = []
        anterior = 0
        for n, t in enumerate(self.voltas, 1):
            textos.append(f"{n:>2}   +{decimos(t - anterior)}   {decimos(t)}")
            anterior = t
        self.lista.set_text("\n".join(reversed(textos)))

    def zerar(self):
        self.inicio = None
        self.somado = 0.0
        self.voltas = []
        self.lista.set_text("")
        self.atualizar()

    def atualizar(self):
        t = self.total()
        self.tempo.set_text(decimos(t))
        self.principal.set_label("Pausar" if self.contando else "Continuar" if t else "Iniciar")
        self.volta.set_sensitive(self.contando)
        self.zero.set_sensitive(t > 0)


class Temporizador(Pagina):
    def __init__(self):
        super().__init__()
        self.fim = None
        self.resta = 25 * 60.0
        self.tempo = rotulo("tempo")
        self.minutos = Gtk.SpinButton.new_with_range(1, 600, 1)
        self.minutos.set_value(25)
        self.minutos.connect("value-changed", lambda s: self.definir(s.get_value_as_int()))
        self.principal = botao("Iniciar", self.alternar)
        prontos = [botao(f"{m} min", lambda m=m: self.escolher(m)) for m in (5, 15, 25, 50)]
        self.append(self.tempo)
        self.append(linha(*prontos))
        self.append(linha(Gtk.Label(label="Minutos", xalign=0), self.minutos))
        self.append(linha(
            self.principal, botao("Zerar", lambda: self.definir(self.minutos.get_value_as_int()))))
        self.atualizar()

    @property
    def contando(self):
        return self.fim is not None

    def definir(self, minutos):
        self.fim = None
        self.resta = minutos * 60.0
        self.atualizar()

    def escolher(self, minutos):
        self.minutos.set_value(minutos)
        self.definir(minutos)

    def alternar(self):
        if self.contando:
            self.resta = max(0.0, self.fim - agora())
            self.fim = None
        else:
            self.fim = agora() + self.resta
        self.atualizar()

    def atualizar(self):
        if self.contando and agora() >= self.fim:
            minutos = self.minutos.get_value_as_int()
            self.definir(minutos)
            avisar(minutos)
            return
        resta = self.fim - agora() if self.contando else self.resta
        self.tempo.set_text(hms(resta + 0.999))
        self.principal.set_label("Pausar" if self.contando else "Iniciar")


def avisar(minutos):
    for cmd in (
        ["notify-send", "-a", "Relógio", "-u", "critical", "Tempo esgotado", f"Temporizador de {minutos} min"],
        ["pw-play", "/usr/share/sounds/freedesktop/stereo/complete.oga"],
    ):
        try:
            subprocess.Popen(cmd, stderr=subprocess.DEVNULL)
        except FileNotFoundError:
            pass


class Janela(Gtk.Window):
    def __init__(self, laco):
        super().__init__(title="Relógio")
        self.laco = laco
        self.set_default_size(400, 330)
        self.crono = Cronometro()
        self.timer = Temporizador()
        abas = Gtk.Notebook()
        for pagina, nome in ((self.crono, "Cronômetro"), (self.timer, "Temporizador")):
            abas.append_page(pagina, Gtk.Label(label=nome))
        self.set_child(abas)
        self.connect("close-request", lambda *_: self.esconder())
        teclado = Gtk.EventControllerKey()
        teclado.connect("key-pressed", self.tecla)
        self.add_controller(teclado)
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGUSR1, self.trocar)
        GLib.timeout_add(100, self.tique)
        self.present()
        self.crono.principal.grab_focus()

    def contando(self):
        # cronômetro pausado também conta: não pode perder o tempo marcado
        return self.crono.contando or self.crono.somado > 0 or self.timer.contando

    def esconder(self):
        if not self.contando():
            self.laco.quit()
        self.set_visible(False)
        return True

    def trocar(self):
        if self.get_visible():
            self.esconder()
        else:
            self.present()
        return True

    def tecla(self, _controle, valor, _codigo, _modificadores):
        if valor == Gdk.KEY_Escape:
            return self.esconder()
        return False

    def tique(self):
        if self.crono.contando and self.get_visible():
            self.crono.atualizar()
        if self.timer.contando:
            self.timer.atualizar()
        return True


if __name__ == "__main__":
    estilo = Gtk.CssProvider()
    estilo.load_from_data(CSS)
    Gtk.StyleContext.add_provider_for_display(
        Gdk.Display.get_default(), estilo, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
    laco = GLib.MainLoop()
    janela = Janela(laco)
    laco.run()
