#!/bin/sh
# /etc/greetd/start-greeter.sh — sobe o sway do greeter sem jogar log no TTY
exec sway --unsupported-gpu --config /etc/greetd/sway-regreet.conf >/dev/null 2>&1
