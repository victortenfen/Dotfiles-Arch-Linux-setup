#!/usr/bin/env python3
# Data da Waybar: escolhe a versão mais completa que cabe SEM tirar o relógio do centro.
# Refaz a conta quando muda a bandeja, a lista de workspaces ou o dia.
import calendar
import json
import locale
import os
import socket
import subprocess
import sys
from datetime import date

from gi.repository import Gio, GLib

# Medidas da barra em px (fonte 13px, style.css atual). Se mudar fonte, margens ou os
# módulos da esquerda, ajustar aqui.
LETRA = 8                # largura de cada letra
BORDAS = 27              # bordas + espaço interno da cápsula da data
ESPACO = 267             # espaço da data em tela de 1280 com 5 workspaces e 2 ícones na bandeja
ICONE = 24               # cada ícone da bandeja
BANDEJA_VAZIA = 72       # espaço que a cápsula da bandeja libera quando some (2 ícones)
BOTAO = 36               # cada workspace a mais

SNW = "org.kde.StatusNotifierWatcher"


def versoes(d):
    # da mais completa para a mais curta; dia, mês e ano aparecem em todas
    sem, mes = d.strftime("%A"), d.strftime("%B")
    s3, m3 = sem[:3], mes[:3]
    return [
        f"{sem}, {d.day} de {mes} de {d.year}",
        f"{s3}, {d.day} de {mes} de {d.year}",
        f"{sem}, {d.day} de {m3} de {d.year}",
        f"{s3}, {d.day} de {m3} de {d.year}",
        f"{s3}, {d.day} {m3} {d.year}",
        f"{d.day} {m3} {d.year}",
        d.strftime("%d/%m/%y"),
    ]


def preencher(texto, sobra):
    # o módulo "custom" não estica sozinho: divide a sobra (px) entre os dois lados do texto
    # (o Pango corta metade do espaçamento nas pontas, por isso cada lado leva a sobra inteira)
    lado = max(0, int(sobra)) * 1024
    vao = f"<span size='1' letter_spacing='{lado}'> </span>"
    return f"{vao}{texto}{vao}"


def hypr(o_que):
    return json.loads(subprocess.check_output(["hyprctl", o_que, "-j"], timeout=2))


def icones_bandeja(bus):
    r = bus.call_sync(
        SNW, "/StatusNotifierWatcher", "org.freedesktop.DBus.Properties", "Get",
        GLib.Variant("(ss)", (SNW, "RegisteredStatusNotifierItems")),
        None, Gio.DBusCallFlags.NO_AUTO_START, 1000, None)
    return len(r.unpack()[0])


def espaco_livre(bus):
    livre = ESPACO
    monitores = hypr("monitors")
    nome = os.environ.get("WAYBAR_OUTPUT_NAME")
    m = next((x for x in monitores if x["name"] == nome), monitores[0])
    largura = m["height"] if m["transform"] % 2 else m["width"]
    livre += (largura / m["scale"] - 1280) / 2
    fixos = {str(n) for n in range(1, 6)}
    extras = {w["name"].removeprefix("special:") for w in hypr("workspaces")
              if w["monitor"] == m["name"]} - fixos
    livre -= sum(max(BOTAO, LETRA * len(n) + 20) for n in extras)
    n = icones_bandeja(bus)
    livre += BANDEJA_VAZIA if n == 0 else (2 - n) * ICONE
    return livre


def calendario(d):
    cal = calendar.TextCalendar(calendar.SUNDAY)
    linhas = [f"{d.strftime('%B')} de {d.year}".center(20), cal.formatweekheader(2)]
    for semana in cal.monthdayscalendar(d.year, d.month):
        linhas.append(" ".join(
            "  " if n == 0 else f"<b><u>{n:2}</u></b>" if n == d.day else f"{n:2}" for n in semana))
    return "<tt>" + "\n".join(linhas) + "</tt>"


class Data:
    def __init__(self):
        self.bus = Gio.bus_get_sync(Gio.BusType.SESSION)
        self.ultimo = None
        self.agendado = 0
        self.bus.signal_subscribe(
            None, SNW, None, "/StatusNotifierWatcher", None,
            Gio.DBusSignalFlags.NONE, lambda *_: self.agendar())
        self.ouvir_hyprland()
        GLib.timeout_add_seconds(10, self.tique)
        self.atualizar()

    def ouvir_hyprland(self):
        caminho = (f"{os.environ.get('XDG_RUNTIME_DIR')}/hypr/"
                   f"{os.environ.get('HYPRLAND_INSTANCE_SIGNATURE')}/.socket2.sock")
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        try:
            self.sock.connect(caminho)
        except OSError:
            return  # sem eventos: vale a conferência a cada 10 s
        GLib.io_add_watch(self.sock.fileno(), GLib.IO_IN | GLib.IO_HUP, self.evento)

    def evento(self, *_):
        dados = self.sock.recv(8192)
        if not dados:
            return False
        if any(e in dados for e in (b"createworkspace", b"destroyworkspace", b"moveworkspace",
                                    b"renameworkspace", b"monitoradded", b"monitorremoved")):
            self.agendar()
        return True

    def agendar(self):
        if not self.agendado:
            self.agendado = GLib.timeout_add(60, self.atualizar)

    def tique(self):
        self.atualizar()
        return True

    def atualizar(self):
        self.agendado = 0
        hoje = date.today()
        opcoes = versoes(hoje)
        try:
            livre = espaco_livre(self.bus) - BORDAS - 3 * LETRA  # 3 = ícone + 2 espaços
            texto = next((v for v in opcoes if len(v) * LETRA <= livre), opcoes[-1])
            sobra = livre - len(texto) * LETRA
        except (GLib.Error, OSError, subprocess.SubprocessError, ValueError, LookupError):
            sobra = 0
            texto = opcoes[4]  # sem como medir: versão curta, que não empurra o relógio
        saida = preencher(f"󰃭  {texto}", sobra)
        if (saida, hoje) != self.ultimo:
            self.ultimo = (saida, hoje)
            print(json.dumps({"text": saida, "tooltip": calendario(hoje)}), flush=True)
        return False


if __name__ == "__main__":
    locale.setlocale(locale.LC_TIME, "pt_BR.UTF-8")
    Data()
    try:
        GLib.MainLoop().run()
    except (KeyboardInterrupt, BrokenPipeError):
        sys.exit(0)
