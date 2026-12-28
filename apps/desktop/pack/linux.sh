#!/bin/bash
# Faz os pacotes do Linux com os programas já compilados:
#
#   pack/linux.sh x64|arm64 VERSÃO MOTOR JANELA SYSROOT PASTA
#
# Saem em PASTA: seiva-VERSÃO-linux-*.tar.gz e Seiva-VERSÃO-*.AppImage. JANELA é o seiva compilado com
# pack/clang, e SYSROOT, a pasta de pack/sysroot.sh. O wgpu-native vem de ./build.sh deps.
set -euo pipefail
test $# -eq 6 || { sed -n '4p' "$0" >&2; exit 2; }
version=$2 engine=$3 window=$4 root=$5
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] || { echo "versão estranha: $version" >&2; exit 2; }
case $1 in
    x64) arch=x86_64 runtime=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d ;;
    arm64) arch=aarch64 runtime=00cbdfcf917cc6c0ff6d3347d59e0ca1f7f45a6df1a428a0d6d8a78664d87444 ;;
    *) sed -n '4p' "$0" >&2; exit 2 ;;
esac
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$6"
out=$(cd "$6" && pwd)
libs=$root/usr/lib/$arch-linux-gnu
docs=$root/usr/share/doc

# Sem os cabeçalhos de uma biblioteca, a janela compila sem ela e só falha ao abrir. Melhor saber agora.
needed=$(objdump -p "$window" | sed -n 's/^ *NEEDED *//p')
for lib in libwayland-client.so.0 libxkbcommon.so.0 libxcb.so.1 libwgpu_native.so libharfbuzz.so.0 libfontconfig.so.1 libfreetype.so.6; do
    grep -qx "$lib" <<<"$needed" || { echo "$window foi compilado sem $lib" >&2; exit 1; }
done
grep -q 'RUNPATH.*\[$ORIGIN/../lib\]' <<<"$(readelf -d "$window")" || { echo "$window não procura as bibliotecas ao lado dele: compile-o com SEIVA_SYSROOT" >&2; exit 1; }
for program in "$engine" "$window"; do
    newest=$(objdump -T "$program" | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail -1)
    test "$(printf '%s\nGLIBC_2.35\n' "$newest" | sort -V | tail -1)" = GLIBC_2.35 ||
        { echo "$program pede $newest: ligue-o com o sysroot" >&2; exit 1; }
    versions=$(readelf -V "$program")
    [[ $versions != *GLIBC_ABI_DT_RELR* ]] || { echo "$program tem relocações compactas, que pedem a glibc 2.36" >&2; exit 1; }
done

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
tree=$work/seiva-$version-linux-$1
install -Dm755 "$window" "$tree/bin/seiva"
install -Dm755 "$engine" "$tree/bin/blood-browser"
# Vão junto as que podem faltar em um sistema com ambiente gráfico. As outras precisam ser as do próprio sistema.
install -Dm755 /usr/local/lib/libwgpu_native.so "$tree/lib/libwgpu_native.so"
for lib in libxkbcommon.so.0 libxcb-randr.so.0; do install -m755 "$libs/$lib" "$tree/lib/$lib"; done
install -Dm644 "$here/../assets/seiva.desktop" "$tree/share/applications/seiva.desktop"
install -Dm644 "$here/../assets/seiva.svg" "$tree/share/icons/hicolor/scalable/apps/seiva.svg"
install -Dm644 "$here/../assets/seiva.png" "$tree/share/icons/hicolor/256x256/apps/seiva.png"
"$here/notices.sh" "$here/wgpu-LICENSE.txt" "$docs/libxkbcommon0/copyright" "$docs/libxcb-randr0/copyright" >"$tree/LICENCAS.txt"
install -m755 "$here/instalar.sh" "$tree/instalar.sh"
install -m644 "$here/LEIA-ME.txt" "$tree/LEIA-ME.txt"
epoch=$(git -C "$here" log -1 --format=%ct)
tar -C "$work" --sort=name --mtime="@$epoch" --owner=0 --group=0 --numeric-owner -cf - "${tree##*/}" | gzip -9n >"$out/${tree##*/}.tar.gz"

# O AppImage é a mesma árvore em um disco comprimido, depois de um pequeno programa que o monta e abre.
app=$work/AppDir
mkdir "$app"
cp -R "$tree" "$app/usr"
rm "$app/usr/instalar.sh" "$app/usr/LEIA-ME.txt"
cp "$tree/share/applications/seiva.desktop" "$tree/share/icons/hicolor/256x256/apps/seiva.png" "$app/"
ln -s seiva.png "$app/.DirIcon"
cat >"$app/AppRun" <<'R'
#!/bin/sh
# Os programas que o Seiva abre, como o shell do terminal, não devem achar que são o AppImage.
here=$APPDIR
unset APPDIR APPIMAGE ARGV0 OWD
exec "${here:-$(dirname "$(readlink -f "$0")")}/usr/bin/seiva" "$@"
R
chmod 755 "$app/AppRun"
curl -fsSL --retry 5 --max-time 300 -o "$work/runtime" "https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-$arch"
echo "$runtime  $work/runtime" | sha256sum -c --quiet -
mksquashfs "$app" "$work/disk" -root-owned -noappend -comp zstd -Xcompression-level 19 -all-time "$epoch" -mkfs-time "$epoch" -quiet -no-progress
image=$out/Seiva-$version-$arch.AppImage
cat "$work/runtime" "$work/disk" >"$image"
chmod 755 "$image"
ls -l "$out"
