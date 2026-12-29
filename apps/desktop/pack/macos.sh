#!/bin/bash
# Faz o Seiva.app e um .dmg com ele, em um Mac, com os programas já compilados:
#
#   pack/macos.sh VERSÃO MOTOR JANELA PASTA
#
# A assinatura é ad hoc: sem uma conta de desenvolvedor da Apple, o macOS pede confirmação ao abrir.
set -euo pipefail
test $# -eq 4 || { sed -n '4p' "$0" >&2; exit 2; }
version=$1 engine=$2 window=$3
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] || { echo "versão estranha: $version" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$4"
out=$(cd "$4" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
app=$work/disco/Seiva.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$work/seiva.iconset"
install -m755 "$window" "$app/Contents/MacOS/seiva"
install -m755 "$engine" "$app/Contents/MacOS/blood-browser"
"$here/notices.sh" >"$app/Contents/Resources/LICENCAS.txt"
for size in 16 32 128 256; do
    sips -z $size $size "$here/../assets/seiva.png" --out "$work/seiva.iconset/icon_${size}x$size.png" >/dev/null
    test $size = 256 || sips -z $((size * 2)) $((size * 2)) "$here/../assets/seiva.png" --out "$work/seiva.iconset/icon_${size}x$size@2x.png" >/dev/null
done
iconutil -c icns "$work/seiva.iconset" -o "$app/Contents/Resources/seiva.icns"
cat >"$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>CFBundleName</key><string>Seiva</string>
    <key>CFBundleDisplayName</key><string>Seiva</string>
    <key>CFBundleIdentifier</key><string>io.github.theooliveira.seiva</string>
    <key>CFBundleExecutable</key><string>seiva</string>
    <key>CFBundleIconFile</key><string>seiva</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>${version%%-*}</string>
    <key>CFBundleVersion</key><string>${version%%-*}</string>
    <key>LSMinimumSystemVersion</key><string>15.0</string>
    <key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - --identifier io.github.theooliveira.seiva.motor "$app/Contents/MacOS/blood-browser"
codesign --force --sign - "$app"
codesign --verify --deep --strict --verbose=2 "$app"
ln -s /Applications "$work/disco/Applications"
hdiutil create -quiet -volname Seiva -srcfolder "$work/disco" -format UDZO -ov "$out/Seiva-$version-macos-arm64.dmg"
ls -l "$out"
