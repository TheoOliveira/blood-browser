#!/bin/sh
# Junta as licenças do que vai dentro de um pacote: pack/notices.sh [ARQUIVO...] >LICENCAS.txt
# Os arquivos dados entram no fim, com o nome da pasta em que estão.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
cd "$here/../../.."
cat LICENSE THIRD-PARTY.md
for file in UNICODE-LICENSE.txt pkg/fonts/OFL.txt pkg/avif/NOTICE pkg/webcrypto/LICENSE packaging/blood-notices.md; do
    printf '\n\n======== %s ========\n\n' "$file"
    cat "$file"
done
for file; do
    printf '\n\n======== %s ========\n\n' "$(basename "$(dirname "$file")")/$(basename "$file")"
    cat "$file"
done
