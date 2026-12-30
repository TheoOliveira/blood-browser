#!/bin/sh
# O navegador de janela, em um passo.
#
#   ./build.sh [build|test|deps|install] [--prefix DIR]
#
#   build     compila out/seiva (padrão)
#   test      roda os testes
#   deps      baixa o wgpu-native fixado e o põe em /usr/local (pede sudo se preciso)
#   install   compila e instala em ~/.local, com entrada no menu de aplicativos
set -eu
cd "$(dirname "$0")"

blood_repo=https://github.com/anomalyco/blood.git
blood_commit=37743b769c9addf5c6ed0357caede6d6e8979992 # o mesmo de ../../package.lock (v0.0.21)
wgpu_url=https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.0.0

action=build prefix=${PREFIX:-"$HOME/.local"}
while test $# -gt 0; do
    case $1 in
        build|test|deps|install) action=$1 ;;
        --prefix) test $# -ge 2 || { echo "--prefix precisa de uma pasta" >&2; exit 2; }; prefix=$2; shift ;;
        *) sed -n '4,9p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2 ;;
    esac
    shift
done

work=
trap 'test -z "$work" || rm -rf "$work"' EXIT

deps() {
    case $(uname -sm) in
        "Linux x86_64") wgpu=wgpu-linux-x86_64-release.zip sha=cf614af80f23c6364a13f6569e7ae4ca7367ebf6062e3d3d6e80e205264636b4 ;;
        "Linux aarch64") wgpu=wgpu-linux-aarch64-release.zip sha=d763c855a15ab77d43638769514e4cb24b2ab025928160ffbd8b791b1d5a083f ;;
        *) echo "deps só conhece Linux; no macOS ele não é preciso" >&2; exit 1 ;;
    esac
    work=$(mktemp -d)
    curl -fsSL "$wgpu_url/$wgpu" -o "$work/w.zip"
    echo "$sha  $work/w.zip" | sha256sum -c - >/dev/null
    (cd "$work" && unzip -q w.zip)
    as=; test -w /usr/local/lib || as=sudo
    $as mkdir -p /usr/local/include/webgpu
    $as install -m 644 "$work"/include/webgpu/*.h /usr/local/include/webgpu/
    $as install -m 755 "$work/lib/libwgpu_native.so" /usr/local/lib/
    echo "wgpu-native instalado em /usr/local"
}

# Só o pacote `ui` do repositório do Blood pode compilar o C da janela, por isso ele entra como
# membro deste workspace em vez de dependência externa.
# `buttons.patch` lhe acrescenta os botões direito e do meio, e entrega o F11 à janela. `terminal.patch` traduz o terminal e
# lhe tira a parte que fala com servidores: aqui ele só conversa com o shell deste computador. `letters.patch` busca em outras
# fontes do sistema as letras que faltam na da janela, e desenha os emojis em cores, no Linux. `parts.patch` troca só um pedaço de uma imagem que a placa de vídeo já tem, também só no Linux.
# Os testes desses pacotes ficam de fora: pedem outros pacotes que não usamos.
packages() {
    want="$blood_commit $(cat build.sh buttons.patch letters.patch parts.patch terminal.patch | sha256sum | cut -c1-16)"
    test "$(cat pkg/.commit 2>/dev/null || :)" != "$want" || return 0
    test ! -e pkg || test -e pkg/.commit || { echo "pkg/ não foi feita por este script: mova a pasta e rode de novo" >&2; exit 1; }
    work=$(mktemp -d)
    git -C "$work" init -q
    git -C "$work" fetch -q --depth 1 --filter=blob:none "$blood_repo" "$blood_commit"
    git -C "$work" sparse-checkout set pkg/abi pkg/image pkg/pty pkg/ui pkg/verify pkg/vt
    git -C "$work" -c advice.detachedHead=false checkout -q FETCH_HEAD
    git -C "$work" apply "$PWD/buttons.patch" "$PWD/terminal.patch" "$PWD/letters.patch" "$PWD/parts.patch"
    rm "$work/pkg/ui/terminal/transport.blood" "$work"/pkg/ui/terminal/*_tests.blood "$work"/pkg/vt/*_tests.blood "$work"/pkg/pty/*_tests.blood
    mkdir "$work/ready"
    for p in abi image pty ui verify vt; do mv "$work/pkg/$p" "$work/ready/$p"; done
    echo "$want" >"$work/ready/.commit"
    rm -rf pkg
    mv "$work/ready" pkg
}

need() {
    PATH=$HOME/.blood/bin:$PATH
    command -v blood >/dev/null || { echo "falta o Blood: rode ./install.sh toolchain na raiz do repositório" >&2; exit 1; }
    # Para os pacotes: pack/clang liga contra o sysroot. Sem BLOOD_DIRECT_LD=0 o Blood chamaria o ligador sem passar por ele.
    if test -n "${SEIVA_SYSROOT:-}"; then BLOOD_CC=$PWD/pack/clang BLOOD_DIRECT_LD=0; export BLOOD_CC BLOOD_DIRECT_LD; fi
    if test -z "${BLOOD_CC:-}"; then
        for c in clang-19 clang-20 clang-18 clang; do if command -v $c >/dev/null; then BLOOD_CC=$c; export BLOOD_CC; break; fi; done
    fi
}

build() {
    grep -q "VERSION: str = \"$(cat VERSION)\"" app/news.blood || { echo "o número em VERSION difere do de app/news.blood" >&2; exit 1; }
    test -e /usr/local/include/webgpu/webgpu.h || test "$(uname -s)" != Linux || { echo "falta o wgpu-native: rode ./build.sh deps" >&2; exit 1; }
    need; packages
    mkdir -p out
    blood build seiva.main -o out/seiva
}

case $action in
    deps) deps ;;
    build) build ;;
    test) need; packages; blood test app/seiva_tests.blood ;;
    install)
        build
        mkdir -p "$prefix/bin" "$prefix/share/applications"
        install -m 755 out/seiva "$prefix/bin/seiva"
        icon=web-browser
        if test -f assets/seiva.svg; then
            mkdir -p "$prefix/share/icons/hicolor/scalable/apps"
            install -m 644 assets/seiva.svg "$prefix/share/icons/hicolor/scalable/apps/seiva.svg"
            icon=seiva
        fi
        sed "s|^Exec=.*|Exec=\"$prefix/bin/seiva\" %U|; s|^Icon=.*|Icon=$icon|" assets/seiva.desktop >"$prefix/share/applications/seiva.desktop"
        echo "instalado: $prefix/bin/seiva"
        command -v blood-browser >/dev/null || test -x "$prefix/bin/blood-browser" || echo "falta o motor: rode ./install.sh na raiz do repositório"
        ;;
esac
