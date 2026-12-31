#!/bin/bash
# Abre o Seiva com dados novos, no Linux em uma tela de mentira e no macOS na tela mesmo, e confere se a janela e uma página aparecem:
#
#   pack/abre.sh PROGRAMA FOTO.png [ARGUMENTO...]
#
# Pede python3 e, no Linux, xvfb, imagemagick e mesa-vulkan-drivers. Os argumentos vão antes do endereço.
set -euo pipefail
test $# -ge 2 || { sed -n '4p' "$0" >&2; exit 2; }
program=$1 photo=$2
shift 2
work=$(mktemp -d)
number=$((RANDOM % 400 + 100))
pids=()
# O motor sai logo depois da janela, e até lá ainda pode gravar no perfil.
clean() {
    kill "${pids[@]}" 2>/dev/null || true
    wait 2>/dev/null || true
    for _ in {1..20}; do rm -rf "$work" 2>/dev/null && return; sleep 0.25; done
    echo "sobrou $work" >&2
}
trap clean EXIT
export SEIVA_DATA=$work/dados
if test "$(uname -s)" = Darwin; then
    # Aqui a tela é maior que a janela.
    least=10
    shoot() { screencapture -x "$photo" && sips -s format bmp "$photo" --out "$work/foto.bmp" >/dev/null; }
else
    least=40
    Xvfb ":$number" -screen 0 1280x800x24 >/dev/null 2>&1 &
    pids+=($!)
    export DISPLAY=:$number
    unset WAYLAND_DISPLAY
    for _ in {1..50}; do test ! -e "/tmp/.X11-unix/X$number" || break; sleep 0.1; done
    shoot() { import -window root "$photo" && convert "$photo" "BMP3:$work/foto.bmp"; }
fi
# Quanto da foto é verde, em %. Cada monitor muda um pouco a cor, por isso a folga.
cat >"$work/verde.py" <<'P'
import struct, sys
b = open(sys.argv[1], "rb").read()
start, = struct.unpack_from("<I", b, 10)
w, h, _, bits = struct.unpack_from("<iiHH", b, 18)
step, row = bits // 8, (w * bits + 31) // 32 * 4
dots = [b[start + y * row + x * step:][:3] for y in range(0, abs(h), 8) for x in range(0, w, 8)]
print(100 * sum(g > 150 and r < 130 and b < 150 for b, g, r in dots) // len(dots))
P
echo '<title>pacote</title><body style="background:#00c853">' >"$work/p.html"
(cd "$work" && exec python3 -I -m http.server --bind 127.0.0.1 $((number + 20000))) >/dev/null 2>&1 &
pids+=($!)
"$program" "$@" "http://127.0.0.1:$((number + 20000))/p.html" >"$work/saida" 2>&1 &
seiva=$!
pids+=($seiva)
# A página é toda verde: quando o verde toma a tela, motor e janela estão conversando.
for _ in {1..60}; do
    kill -0 $seiva 2>/dev/null || break
    green=$(shoot 2>/dev/null && python3 -I "$work/verde.py" "$work/foto.bmp") || green=0
    if test "$green" -ge $least; then echo "abriu: a página ocupa $green% da tela"; exit; fi
    sleep 0.5
done
echo "a página não apareceu" >&2
cat "$work/saida" >&2
exit 1
