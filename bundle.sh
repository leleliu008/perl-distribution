#!/bin/sh

set -e

COLOR_GREEN='\033[0;32m'
COLOR_PURPLE='\033[0;35m'
COLOR_OFF='\033[0m'

echo() {
    printf '%b\n' "$*"
}

run() {
    printf '%b\n' "${COLOR_PURPLE}==>${COLOR_OFF} ${COLOR_GREEN}$*${COLOR_OFF}"
    "$@"
}

__setup_midnightbsd() {
    run $sudo mport index
    run $sudo mport update perl5 || true
    run $sudo mport install coreutils findutils gsed gmake || true

    run $sudo ln -sf /usr/local/bin/gln        bin/ln
    run $sudo ln -sf /usr/local/bin/gsed       bin/sed
    run $sudo ln -sf /usr/local/bin/gmake      bin/make
    run $sudo ln -sf /usr/local/bin/gfind      bin/find
    run $sudo ln -sf /usr/local/bin/gstat      bin/stat
    run $sudo ln -sf /usr/local/bin/gdate      bin/date
    run $sudo ln -sf /usr/local/bin/ghead      bin/head
    run $sudo ln -sf /usr/local/bin/gnproc     bin/nproc
    run $sudo ln -sf /usr/local/bin/gbase64    bin/base64
    run $sudo ln -sf /usr/local/bin/gunlink    bin/unlink
    run $sudo ln -sf /usr/local/bin/ginstall   bin/install
    run $sudo ln -sf /usr/local/bin/grealpath  bin/realpath
    run $sudo ln -sf /usr/local/bin/gsha256sum bin/sha256sum
}

__setup_dragonflybsd() {
    run $sudo pkg install -y coreutils findutils gsed gmake

    run $sudo ln -sf /usr/local/bin/gln        bin/ln
    run $sudo ln -sf /usr/local/bin/gsed       bin/sed
    run $sudo ln -sf /usr/local/bin/gmake      bin/make
    run $sudo ln -sf /usr/local/bin/gfind      bin/find
    run $sudo ln -sf /usr/local/bin/gstat      bin/stat
    run $sudo ln -sf /usr/local/bin/gdate      bin/date
    run $sudo ln -sf /usr/local/bin/ghead      bin/head
    run $sudo ln -sf /usr/local/bin/gnproc     bin/nproc
    run $sudo ln -sf /usr/local/bin/gbase64    bin/base64
    run $sudo ln -sf /usr/local/bin/gunlink    bin/unlink
    run $sudo ln -sf /usr/local/bin/ginstall   bin/install
    run $sudo ln -sf /usr/local/bin/grealpath  bin/realpath
    run $sudo ln -sf /usr/local/bin/gsha256sum bin/sha256sum
}

__setup_freebsd() {
    FREEBSD_VERSION="$(freebsd-version)"
    FREEBSD_VERSION="${FREEBSD_VERSION%-*}"

    case $FREEBSD_VERSION in
        15.0)
            for x in 'grep-3.12' 'gsed-4.10' 'gmake-4.4.1' 'coreutils-9.12' 'findutils-4.11.0'
            do
                f="$x-freebsd-14.5-amd64.release.tar.xz"
                run curl --fail -LO "https://github.com/leleliu008/uppm-package-repository-freebsd-14.5-amd64/releases/download/2026.12.07/$f"
                run bsdtar xf "$f" --strip-components=1
            done
            ;;
        13.*)
            for x in 'grep-3.12' 'gsed-4.9' 'gmake-4.4.1' 'coreutils-9.4' 'findutils-4.9.0'
            do
                f="$x-freebsd-13.2-amd64.release.tar.xz"
                run curl --fail -LO "https://github.com/leleliu008/uppm-package-repository-freebsd-13.2-amd64/releases/download/2025.07.21/$f"
                run bsdtar xf "$f" --strip-components=1
            done
            ;;
        *)
            run $sudo pkg install -y coreutils findutils gsed gmake

            run $sudo ln -sf /usr/local/bin/gln        bin/ln
            run $sudo ln -sf /usr/local/bin/gsed       bin/sed
            run $sudo ln -sf /usr/local/bin/gmake      bin/make
            run $sudo ln -sf /usr/local/bin/gfind      bin/find
            run $sudo ln -sf /usr/local/bin/gstat      bin/stat
            run $sudo ln -sf /usr/local/bin/gdate      bin/date
            run $sudo ln -sf /usr/local/bin/ghead      bin/head
            run $sudo ln -sf /usr/local/bin/gnproc     bin/nproc
            run $sudo ln -sf /usr/local/bin/gbase64    bin/base64
            run $sudo ln -sf /usr/local/bin/gunlink    bin/unlink
            run $sudo ln -sf /usr/local/bin/ginstall   bin/install
            run $sudo ln -sf /usr/local/bin/grealpath  bin/realpath
            run $sudo ln -sf /usr/local/bin/gsha256sum bin/sha256sum
    esac
}

__setup_openbsd() {
    run $sudo pkg_add coreutils findutils gsed gmake libarchive

    run $sudo ln -sf /usr/local/bin/gln        bin/ln
    run $sudo ln -sf /usr/local/bin/gsed       bin/sed
    run $sudo ln -sf /usr/local/bin/gmake      bin/make
    run $sudo ln -sf /usr/local/bin/gfind      bin/find
    run $sudo ln -sf /usr/local/bin/gstat      bin/stat
    run $sudo ln -sf /usr/local/bin/gdate      bin/date
    run $sudo ln -sf /usr/local/bin/ghead      bin/head
    run $sudo ln -sf /usr/local/bin/gnproc     bin/nproc
    run $sudo ln -sf /usr/local/bin/gbase64    bin/base64
    run $sudo ln -sf /usr/local/bin/gunlink    bin/unlink
    run $sudo ln -sf /usr/local/bin/ginstall   bin/install
    run $sudo ln -sf /usr/local/bin/grealpath  bin/realpath
    run $sudo ln -sf /usr/local/bin/gsha256sum bin/sha256sum
}

__setup_netbsd() {
    NETBSD_VERSION="$(uname -r)"

    case $NETBSD_VERSION in
        10.0)
            for x in 'grep-3.12' 'gsed-4.9' 'gmake-4.4.1' 'coreutils-9.4' 'findutils-4.9.0' 'bsdtar-3.8.1'
            do
                f="$x-netbsd-10.0-amd64.release.tar.xz"
                run curl --fail -LO "https://github.com/leleliu008/uppm-package-repository-netbsd-10.0-amd64/releases/download/2025.07.25/$f"
                run tar xf "$f" --strip-components=1
            done
            ;;
        9.*)
            for x in 'grep-3.12' 'gsed-4.9' 'gmake-4.4.1' 'coreutils-9.4' 'findutils-4.9.0' 'bsdtar-3.8.1'
            do
                f="$x-netbsd-9.2-amd64.release.tar.xz"
                run curl --fail -LO "https://github.com/leleliu008/uppm-package-repository-netbsd-9.2-amd64/releases/download/2025.07.23/$f"
                run tar xf "$f" --strip-components=1
            done
            ;;
        *)
            run $sudo pkgin -y update
            run $sudo pkgin -y install coreutils findutils gsed gmake bsdtar

            run $sudo ln -sf /usr/pkg/bin/gln        bin/ln
            run $sudo ln -sf /usr/pkg/bin/gsed       bin/sed
            run $sudo ln -sf /usr/pkg/bin/gmake      bin/make
            run $sudo ln -sf /usr/pkg/bin/gfind      bin/find
            run $sudo ln -sf /usr/pkg/bin/gstat      bin/stat
            run $sudo ln -sf /usr/pkg/bin/gdate      bin/date
            run $sudo ln -sf /usr/pkg/bin/ghead      bin/head
            run $sudo ln -sf /usr/pkg/bin/gnproc     bin/nproc
            run $sudo ln -sf /usr/pkg/bin/gbase64    bin/base64
            run $sudo ln -sf /usr/pkg/bin/gunlink    bin/unlink
            run $sudo ln -sf /usr/pkg/bin/ginstall   bin/install
            run $sudo ln -sf /usr/pkg/bin/grealpath  bin/realpath
            run $sudo ln -sf /usr/pkg/bin/gsha256sum bin/sha256sum
            ;;
    esac
}

__setup_macos() {
    NATIVE_PLATFORM_ARCH="$(uname -m)"

    if [ "$NATIVE_PLATFORM_ARCH" = arm64 ] ; then
        for x in 'grep-3.12' 'gsed-4.10' 'gmake-4.4.1' 'coreutils-9.9' 'findutils-4.10.0'
        do
            f="$x-MacOSX-15.0-arm64.tar.xz"
            run curl --fail -LO "https://github.com/leleliu008/uppm-package-repository-macos-15.0-arm64/releases/download/2026.08.10.1/$f"
            run bsdtar xf "$f" --strip-components=1
        done
    else
        for x in 'grep-3.11' 'gsed-4.9' 'gmake-4.4.1' 'coreutils-9.5' 'findutils-4.10.0'
        do
            f="$x-MacOSX-15.0-x86_64.release.tar.xz"
            run curl --fail -LO "https://github.com/leleliu008/uppm-package-repository-macos-15.0-x86_64/releases/download/2025.03.12/$f"
            run bsdtar xf "$f" --strip-components=1
        done
    fi
}

__setup_linux() {
    . /etc/os-release

    case $ID in
        ubuntu)
            run $sudo apt-get -y update
            run $sudo apt-get -y install curl sed libarchive-tools make gcc
            run $sudo ln -sf /usr/bin/make bin/gmake
            run $sudo ln -sf /usr/bin/sed  bin/gsed
            ;;
        alpine)
            run $sudo apk update
            run $sudo apk add sed libarchive-tools make gcc libc-dev linux-headers
            run $sudo ln -sf /usr/bin/make bin/gmake
            run $sudo ln -sf     /bin/sed  bin/gsed
    esac
}

######################################################

export LANG='en_US.UTF-8'
export GITHUB_ACTIONS='true'

############################

unset IFS

unset sudo

[ "$(id -u)" -eq 0 ] || sudo=sudo

############################

TARGET_PLATFORM_TYPE="${2%%-*}"

install -d bin/

export PATH="$PWD/bin:$PATH"

[ -f cacert.pem ] && run export SSL_CERT_FILE="$PWD/cacert.pem"

__setup_$TARGET_PLATFORM_TYPE

######################################################

PREFIX="perl-$1-$2"

run $sudo install -d -g $(id -g) -o $(id -u) "$PREFIX"

run ./build.sh install --prefix="$PREFIX"

######################################################

run mv *.md *.sh *.pl *.txt *.c *.h "$PREFIX/"

run cd "$PREFIX/"

######################################################

if [ "$TARGET_PLATFORM_TYPE" != macos ] ; then
    gsed -i 's|-bundle -undefined dynamic_lookup|-shared|' config.pl
fi

CONFIG_HEAVY_FILEPATH="$(find "lib/$1" -mindepth 2 -maxdepth 2 -type f -name 'Config_heavy.pl' -print -quit)"
CONFIG_DIR="${CONFIG_HEAVY_FILEPATH%/*}"
CONFIG_PM_FILEPATH="$CONFIG_DIR/Config.pm"

gsed -i "s|CONFIG_DIR|$CONFIG_DIR|" config.pl

gsed -i -e '/tie returns the object/r config.pl' -e '/cc => /d' -e '/version => /r config.txt' "$CONFIG_PM_FILEPATH"

if [ -r /usr/include/crypt.h ] ; then
    cp  /usr/include/crypt.h .

    gsed -i '/<sys\/cdefs.h>/r sys-cdefs.h' crypt.h
    gsed -i '/<sys\/cdefs.h>/d' crypt.h

    mv crypt.h "$CONFIG_DIR/CORE/"
fi

######################################################

unset CC

CC="$(command -v cc || command -v clang || command -v gcc)" || abort 1 'C Compiler not found.'

CC="$CC -std=gnu99 -Os -flto"

if [ "$TARGET_PLATFORM_TYPE" = macos ] ; then
    CC="$CC -Wl,-S"
else
    CC="$CC -Wl,-s -static"
fi

######################################################

if [ "$TARGET_PLATFORM_TYPE" = linux ] ; then
    run $CC -o elftool-print-needed      elftool-print-needed.c
    run $CC -o elftool-print-interpreter elftool-print-interpreter.c

    PERL="bin/perl$1"

    NEEDEDs="$(./elftool-print-needed "$PERL")"

    DYNAMIC_LOADER_PATH="$(./elftool-print-interpreter "$PERL")"
    DYNAMIC_LOADER_NAME="${DYNAMIC_LOADER_PATH##*/}"

    gsed -i "s|ld-linux-x86-64\.so\.2|$DYNAMIC_LOADER_NAME|" perl.c
fi

######################################################

run mv perl.c bin/

run cd bin/

run rm perl

run mv "perl$1" perl.exe

run $CC perl.c -o perl
run $CC perl.c -o perl-shim -DSCRIPT_MODE

for f in *
do
    [ -f "$f" ] || continue

    X="$(head -c2 "$f")"

    if [ "$X" = '#!' ] ; then
        Y="$(head -n 1 "$f")"
        Z="${Y##*/}"

        if [ "$Z" = perl ] ; then
            gsed -i '1,4d' "$f"
            run mv "$f" "$f.pl"
            run chmod a-x "$f.pl"
            run ln -s perl-shim "$f"
        fi
    fi
done

######################################################

if [ "$TARGET_PLATFORM_TYPE" = linux ] ; then
    run install -d runtime/
    run cd         runtime/

    for FILENAME in $NEEDEDs
    do
        FILEPATH="$(gcc -print-file-name="$FILENAME")"
        run cp -L "$FILEPATH" .
    done

    [ -f    "$DYNAMIC_LOADER_NAME" ] || {
        case $DYNAMIC_LOADER_NAME in
            ld-musl-*.so.1)
                run ln -s "libc.musl${DYNAMIC_LOADER_NAME#ld-musl}" "$DYNAMIC_LOADER_NAME"
        esac
    }

    run cd ..
fi

######################################################

run cd ..

if [ "$TARGET_PLATFORM_TYPE" = macos ] ; then
    :
else
    run readelf -d bin/perl.exe
fi

export PATH="$PWD/bin:$PATH"

run cd ..

######################################################

run command -v perl

run perl --help
run perl --version
run perl -e 'print $^X'
run perl -V:prefix
run perl -V

######################################################

if command -v curl > /dev/null ; then
    FETCH_TOOL='curl --fail -LO'
elif command -v wget > /dev/null ; then
    FETCH_TOOL=wget
else
    abort 1 'none of curl, wget, axel, aria2c command was found.'
fi

install -d test-src
cd test-src
run $FETCH_TOOL https://github.com/openssl/openssl/releases/download/openssl-3.5.10/openssl-3.5.10.tar.gz
run bsdtar xf openssl-3.5.10.tar.gz --strip-components=1

gsed -i 's|armv7-a|armv7-a+fp|g' util/perl/OpenSSL/config.pm

if [ "$TARGET_PLATFORM_TYPE" = midnightbsd ] ; then
    OPENSSL_TARGET='BSD-x86_64'
else
    OPENSSL_TARGET=
fi

run ./config "--prefix=$PWD/out" no-shared no-tests no-ssl3 no-ssl3-method no-zlib --libdir=lib --openssldir=/etc/ssl $OPENSSL_TARGET
run perl configdata.pm --dump
run gmake build_libs --jobs=2
run gmake install_dev

run cd ..

######################################################

run bsdtar cvaPf "$PREFIX.tar.xz" "$PREFIX"
