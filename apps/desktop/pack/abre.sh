#!/bin/bash
# Abre um pacote do Linux em uma tela de mentira, com dados novos, e confere se a janela e uma página aparecem:
#
#   pack/abre.sh PROGRAMA FOTO.png [ARGUMENTO...]
#
# Pede xvfb, xdotool, imagemagick e mesa-vulkan-drivers. Os argumentos vão antes do endereço.
set -euo pipefail
test $# -ge 2 || { sed -n '4p' "$0" >&2; exit 2; }
program=$1 photo=$2
shift 2
work=$(mktemp -d)
number=$((RANDOM % 400 + 100))
pids=()
trap 'kill "${pids[@]}" 2>/dev/null || true; wait 2>/dev/null || true; rm -rf "$work"' EXIT
Xvfb ":$number" -screen 0 1280x800x24 >/dev/null 2>&1 &
pids+=($!)
export DISPLAY=:$number SEIVA_DATA=$work/dados
unset WAYLAND_DISPLAY
echo '<title>pacote</title><body style="background:#00c853">' >"$work/p.html"
(cd "$work" && exec python3 -I -m http.server --bind 127.0.0.1 $((number + 20000))) >/dev/null 2>&1 &
pids+=($!)
for _ in {1..50}; do test ! -e "/tmp/.X11-unix/X$number" || break; sleep 0.1; done
"$program" "$@" "http://127.0.0.1:$((number + 20000))/p.html" >"$work/saida" 2>&1 &
pids+=($!)
# A página é toda verde: quando o verde toma a tela, motor e janela estão conversando.
for _ in {1..60}; do
    kill -0 "${pids[2]}" 2>/dev/null || break
    import -window root "$photo" 2>/dev/null || true
    green=$(convert "$photo" -fuzz 3% -fill white -opaque '#00c853' -fill black +opaque white -format '%[fx:int(mean*100)]' info: 2>/dev/null || echo 0)
    if test "$green" -ge 40; then echo "abriu: a página ocupa $green% da tela"; exit; fi
    sleep 0.5
done
echo "a página não apareceu" >&2
cat "$work/saida" >&2
exit 1
