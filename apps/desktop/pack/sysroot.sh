#!/bin/sh
# As bibliotecas do Ubuntu 22.04 (glibc 2.35) contra as quais os pacotes do Linux são ligados, para que
# abram também em sistemas mais antigos que a máquina que os compila:
#
#   pack/sysroot.sh x64|arm64 PASTA
#
# Os pacotes vêm do arquivo datado do Ubuntu e são conferidos com os SHA-256 de jammy-*.sha256.
set -eu
case ${1:-} in
    x64) triple=x86_64-linux-gnu ;;
    arm64) triple=aarch64-linux-gnu ;;
    *) sed -n '5p' "$0" >&2; exit 2 ;;
esac
test $# -eq 2 || { sed -n '5p' "$0" >&2; exit 2; }
sums=$(cd "$(dirname "$0")" && pwd)/jammy-$1.sha256
mkdir -p "$2"
root=$(cd "$2" && pwd)
mark=$root/.pronto-$1-$(sha256sum "$sums" | cut -c1-16)
test ! -e "$mark" || { echo "$root"; exit 0; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
base=https://snapshot.ubuntu.com/ubuntu/20260101T000000Z
sed "s|^[0-9a-f]*  \(.*/\)\(.*\)|url = \"$base/\1\2\"\noutput = \"\2\"|" "$sums" |
    curl -fsSL --retry 5 --max-time 300 --parallel --parallel-max 6 -K -
sed 's|  .*/|  |' "$sums" | sha256sum -c --quiet - >&2
for deb in *.deb; do
    dpkg-deb -x "$deb" "$root"
    dpkg-deb -c "$deb" | sed -n 's|^l.* \./\(.*\) -> /\(.*\)$|\1 \2|p' >>links
done
# Um link absoluto apontaria para a máquina que compila: no lugar dele fica uma cópia do arquivo.
while read -r link target; do
    test -f "$root/$target" || continue
    rm -f "$root/$link"
    cp "$root/$target" "$root/$link"
done <links
test -e "$root/usr/lib/$triple/crt1.o" && test -e "$root/lib/$triple/libc.so.6" || { echo "sysroot incompleto" >&2; exit 1; }
touch "$mark"
echo "$root"
