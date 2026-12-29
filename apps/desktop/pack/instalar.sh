#!/bin/sh
# Instala o Seiva desta pasta para o seu usuário, com entrada no menu de aplicativos:
#
#   ./instalar.sh             instala, ou atualiza
#   ./instalar.sh --remover   tira o programa; abas, senhas e histórico ficam
set -eu
cd "$(dirname "$0")"
prefix=$HOME/.local
own=$prefix/lib/seiva
menu=$prefix/share/applications/seiva.desktop
icon=$prefix/share/icons/hicolor/scalable/apps/seiva.svg
case ${1:-} in
    '') ;;
    --remover)
        rm -rf "$own"
        test "$(readlink "$prefix/bin/seiva" 2>/dev/null)" != "$own/bin/seiva" || rm -f "$prefix/bin/seiva"
        rm -f "$menu" "$icon"
        echo "Seiva removido. Seus dados continuam em ${XDG_DATA_HOME:-$prefix/share}/seiva"
        exit ;;
    *) sed -n '4,5p' "$0" >&2; exit 2 ;;
esac
test -x bin/seiva && test -x bin/blood-browser || { echo "rode este script de dentro da pasta do pacote" >&2; exit 1; }
mkdir -p "$prefix/lib" "$prefix/bin" "$(dirname "$menu")" "$(dirname "$icon")"
# A cópia nova fica pronta ao lado antes de tomar o lugar da antiga.
rm -rf "$own.novo"
mkdir "$own.novo"
cp -R bin lib share LICENCAS.txt "$own.novo/"
rm -rf "$own"
mv "$own.novo" "$own"
ln -sfn "$own/bin/seiva" "$prefix/bin/seiva"
cp share/icons/hicolor/scalable/apps/seiva.svg "$icon"
sed "s|^Exec=.*|Exec=\"$own/bin/seiva\" %U|" share/applications/seiva.desktop >"$menu"
echo "Seiva instalado. Procure por ele no menu, ou rode: $prefix/bin/seiva"
