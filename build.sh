#!/bin/sh

# Copyright (c) 2024-2026 刘富频
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     https://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
############################################################################

ARG0="$0"

set -e

unset IFS

COLOR_RED='\033[0;31m'
COLOR_GREEN='\033[0;32m'
COLOR_YELLOW='\033[0;33m'
COLOR_BLUE='\033[0;94m'
COLOR_PURPLE='\033[0;35m'
COLOR_OFF='\033[0m'

echo() {
    printf '%b\n' "$*"
}

note() {
    printf '%b\n' "🔔  ${COLOR_YELLOW}$*${COLOR_OFF}" >&2
}

warn() {
    printf '%b\n' "⚠️   ${COLOR_YELLOW}$*${COLOR_OFF}" >&2
}

success() {
    printf '%b\n' "✅  ${COLOR_GREEN}$*${COLOR_OFF}" >&2
}

abort() {
    EXIT_STATUS_CODE="$1"
    shift
    printf '%b\n' "💔  ${COLOR_RED}$*${COLOR_OFF}" >&2
    exit "$EXIT_STATUS_CODE"
}

run() {
    printf '%b\n' "${COLOR_PURPLE}==>${COLOR_OFF} ${COLOR_GREEN}$*${COLOR_OFF}" >&2
    "$@"
}

isInteger() {
    case "${1#[+-]}" in
        (*[!0123456789]*) return 1 ;;
        ('')              return 1 ;;
        (*)               return 0 ;;
    esac
}

sha256sum_of_file() {
    sha256sum "$1" | cut -d ' ' -f1
}

sha256sum_of_str() {
    printf '%s\n' "$1" | sha256sum | cut -d ' ' -f1
}

wfetch() {
    unset FETCH_UTS
    unset FETCH_SHA

    unset FETCH_URL
    unset FETCH_URL_HOST
    unset FETCH_URL_FILENAME

    unset FETCH_OUTPUT_FILETYPE
    unset FETCH_OUTPUT_FILENAME
    unset FETCH_OUTPUT_FILEPATH

    unset FETCH_BUFFER_FILENAME

    unset FETCH_SHA256_EXPECTED

    ###########################################

    [ -z "$1" ] && abort 1 'wfetch <URL> <SHA256SUM> , <URL> must be non-empty.'
    [ -z "$2" ] && abort 1 'wfetch <URL> <SHA256SUM> , <SHA256SUM> must be non-empty.'

    FETCH_SHA256_EXPECTED="$2"

    ###########################################

    if [ -n "$URLMAP" ] ; then
        FETCH_URL="$("$URLMAP" "$1")"
    else
        FETCH_URL="$1"
    fi

    ###########################################

    FETCH_URL_FILENAME="${1##*/}"

    case $FETCH_URL_FILENAME in
        *.tar.gz)
            FETCH_OUTPUT_FILETYPE='tgz'
            ;;
        *.tar.xz)
            FETCH_OUTPUT_FILETYPE='txz'
            ;;
        *.tar.bz2)
            FETCH_OUTPUT_FILETYPE='tbz2'
            ;;
    esac

    ###########################################

    FETCH_OUTPUT_FILENAME="$FETCH_SHA256_EXPECTED.$FETCH_OUTPUT_FILETYPE"
    FETCH_OUTPUT_FILEPATH="$DOWNLOAD_DIR/$FETCH_OUTPUT_FILENAME"

    ###########################################

    if [ -f "$FETCH_OUTPUT_FILEPATH" ] ; then
        if [ "$(sha256sum_of_file "$FETCH_OUTPUT_FILEPATH")" = "$FETCH_SHA256_EXPECTED" ] ; then
            return 0
        fi
    fi

    ###########################################

    FETCH_UTS="$(date +%s)"

    FETCH_SHA="$(sha256sum_of_str "$FETCH_URL:$$:$FETCH_UTS")"

    FETCH_BUFFER_FILENAME="$FETCH_SHA.tmp"

    ###########################################

    case "${FETCH_TOOL##*/}" in
        curl)
            FETCH_ARGS="-o $FETCH_BUFFER_FILENAME --fail --retry 20 --retry-delay 30 --location"
            ;;
        wget)
            FETCH_ARGS="-O $FETCH_BUFFER_FILENAME --timeout=60"
            ;;
        axel)
            FETCH_ARGS="-o $FETCH_BUFFER_FILENAME"
            ;;
        aria2c)
            FETCH_ARGS="-o $FETCH_BUFFER_FILENAME"
            ;;
    esac

    ###########################################

    run install -d "$DOWNLOAD_DIR"
    run cd         "$DOWNLOAD_DIR"

    ###########################################

    for i in 0 1 2 3 4
    do
        case $i in
            0)  ;;
            1)  SKIP_STEP23=

                FETCH_URL_HOST="$(printf '%s\n' "$FETCH_URL" | sed -E 's|^https?://([^/]+)/.*|\1|')"

                if [ "$FETCH_URL_HOST" != 'ftp.gnu.org' ] ; then
                    continue
                fi

                FETCH_URL="$(printf '%s\n' "$FETCH_URL" | sed 's|ftp\.gnu\.org|mirrors.kernel.org|')"

                SKIP_STEP23=1
                ;;
            2)
                if [ "$SKIP_STEP23" = 1 ] ; then
                    continue
                fi

                if [ "$FETCH_URL_HOST" = 'distfiles.macports.org' ] ; then
                    SKIP_STEP23=1
                    continue
                fi

                MACPORTS_PKGNAME="${FETCH_URL_FILENAME%-*}"
                FETCH_URL="https://distfiles.macports.org/$MACPORTS_PKGNAME/$FETCH_URL_FILENAME"
                ;;
            3)
                if [ "$SKIP_STEP23" = 1 ] ; then
                    continue
                fi

                case $MACPORTS_PKGNAME in
                    lib)FETCH_URL="https://distfiles.macports.org/${MACPORTS_PKGNAME#lib}/$FETCH_URL_FILENAME" ;;
                    *)  FETCH_URL="https://distfiles.macports.org/lib$MACPORTS_PKGNAME/$FETCH_URL_FILENAME"
                esac
                ;;
            4)  FETCH_URL="https://fossies.org/linux/misc/$FETCH_URL_FILENAME"
                ;;
        esac

        run "$FETCH_TOOL" $FETCH_ARGS "$FETCH_URL" && break
    done

    ###########################################

    if [ $? -eq 0 ] ; then
        FETCH_SHA256_ACTUAL="$(sha256sum_of_file "$FETCH_BUFFER_FILENAME")"

        if [ "$FETCH_SHA256_ACTUAL" != "$FETCH_SHA256_EXPECTED" ] ; then
            abort 1 "sha256sum mismatch.\n    expect : $FETCH_SHA256_EXPECTED\n    actual : $FETCH_SHA256_ACTUAL\n"
        fi

        run mv "$FETCH_BUFFER_FILENAME" "$FETCH_OUTPUT_FILENAME"

        run cd -
    fi
}

############################################################################

package_info_perl() {
    PACKAGE_SRC_URL='https://www.cpan.org/src/5.0/perl-5.44.0.tar.xz'
    PACKAGE_SRC_URI='https://distfiles.macports.org/perl5.44/perl-5.44.0.tar.xz'
    PACKAGE_SRC_SHA='505cf43912e9480495c344c70260452e32aa2a73c546a026b3f100053b23ce91'

    if [ "$NATIVE_PLATFORM_TYPE" = darwin ] ; then
        EXTRA_CONFIGURE_ARGS="-Dccflags=\"\$CFLAGS\" -Dldflags=\"\$LDFLAGS\" -Dcppflags=\"\$CPPFLAGS\""
    else
        EXTRA_CONFIGURE_ARGS="-Accflags=\"\$CFLAGS\" -Aldflags=\"\$LDFLAGS\" -Acppflags=\"\$CPPFLAGS\""

        if [ "$NATIVE_PLATFORM_TYPE" = linux ] ; then
            # https://github.com/Perl/perl5/issues/22913
            EXTRA_CONFIGURE_ARGS="$EXTRA_CONFIGURE_ARGS -Ud_procselfexe"
        fi
    fi

    PACKAGE_INSTALL='configure -des -Dmake=gmake -Duselargefiles -Duseshrplib=false -Dusethreads -Dusenm=false -Dusedl=true -Duserelocatableinc=true -Dman1dir=none -Dman3dir=none "-Dprefix=$PACKAGE_INSTALL_DIR" "-Dcc=$CC" "-Dar=$AR" $EXTRA_CONFIGURE_ARGS'
}

configure() {
    run ./Configure "$@"
    run "$GMAKE" "--jobs=$BUILD_NJOBS"
    run "$GMAKE" install
}

package_info_unset() {
    unset PACKAGE_SRC_URL
    unset PACKAGE_SRC_URI
    unset PACKAGE_SRC_SHA
    unset PACKAGE_DEP_PKG
    unset PACKAGE_DOPATCH
    unset PACKAGE_INSTALL
    unset PACKAGE_DOTWEAK
}

############################################################################

install_the_given_package() {
    [ -z "$1" ] && abort 1 'install_the_given_package <PACKAGE-NAME> , <PACKAGE-NAME> is unspecified.'

    package_info_unset
    package_info_$1

    ##############################

    for PACKAGE_DEPENDENCY in $PACKAGE_DEP_PKG
    do
        (install_the_given_package "$PACKAGE_DEPENDENCY")
    done

    ##############################

    if [ -f "$PACKAGE_INSTALL_DIR/$1.yml" ] ; then
        note "package '$1' already has been installed, skipped."
        return 0
    else
        note "package '$1' is being installed."
    fi

    ##############################

    FNAME="${PACKAGE_SRC_URL##*/}"

    case $FNAME in
        *.tar.gz)
            PACKAGE_SRC_FILETYPE='.tgz'
            ;;
        *.tar.xz)
            PACKAGE_SRC_FILETYPE='.txz'
            ;;
        *.tar.lz)
            PACKAGE_SRC_FILETYPE='.tlz'
            ;;
        *.tar.bz2)
            PACKAGE_SRC_FILETYPE='.tbz2'
            ;;
    esac

    ##############################

    wfetch "$PACKAGE_SRC_URL" "$PACKAGE_SRC_SHA"

    ##############################

    PACKAGE_WORKING_DIR="$SESSION_DIR/$1"

    ##############################

    run install -d "$PACKAGE_WORKING_DIR/src"
    run cd         "$PACKAGE_WORKING_DIR/src"

    ##############################

    run "$TAR" xf "$FETCH_OUTPUT_FILEPATH" --strip-components=1 --no-same-owner

    ##############################

    if [ -n  "$PACKAGE_DOPATCH" ] ; then
        eval "$PACKAGE_DOPATCH"
    fi

    ##############################

    if [ "$DUMP_ENV" = 1 ] ; then
        run export -p
    fi

    ##############################

    if [ -n  "$PACKAGE_INSTALL" ] ; then
        eval "$PACKAGE_INSTALL"
    else
        abort 1 "PACKAGE_INSTALL variable is not set for package '$1'"
    fi

    ##############################

    run cd "$PACKAGE_INSTALL_DIR"

    ##############################

    if [ -n  "$PACKAGE_DOTWEAK" ] ; then
        eval "$PACKAGE_DOTWEAK"
    fi

    ##############################

    run cd "$PACKAGE_INSTALL_DIR"

    ##############################

    PACKAGE_INSTALL_UTS="$(date +%s)"

    cat > "$1.yml" <<EOF
src-url: $PACKAGE_SRC_URL
src-uri: $PACKAGE_SRC_URI
src-sha: $PACKAGE_SRC_SHA
dep-pkg: $PACKAGE_DEP_PKG
install: $PACKAGE_INSTALL
builtat: $PACKAGE_INSTALL_UTS
prefix:  $PACKAGE_INSTALL_DIR
EOF

    ##############################

    cat > toolchain.yml <<EOF
cc: $CC
ar: $AR
ranlib: $RANLIB
profile: $PROFILE
ccflags: $CFLAGS
ldflags: $LDFLAGS
EOF
}

############################################################################

inspect_install_arguments() {
    unset PROFILE

    unset LOG_LEVEL

    unset BUILD_NJOBS

    unset ENABLE_LTO

    unset REQUEST_TO_KEEP_SESSION_DIR

    unset SPECIFIED_PACKAGE_LIST

    unset SESSION_DIR
    unset DOWNLOAD_DIR
    unset PACKAGE_INSTALL_DIR

    unset DUMP_ENV
    unset DUMP_HTTP

    unset VERBOSE_GMAKE

    unset DEBUG_CC
    unset DEBUG_LD

    while [ -n "$1" ]
    do
        case $1 in
            -x) set -x ;;
            -q) LOG_LEVEL=0 ;;
            -v) LOG_LEVEL=2

                DUMP_ENV=1
                DUMP_HTTP=1

                VERBOSE_GMAKE=1

                DEBUG_CC=1
                DEBUG_LD=1
                ;;
            -v-env)
                DUMP_ENV=1
                ;;
            -v-http)
                DUMP_HTTP=1
                ;;
            -v-gmake)
                VERBOSE_GMAKE=1
                ;;
            -v-cc)
                DEBUG_CC=1
                ;;
            -v-ld)
                DEBUG_LD=1
                ;;
            --profile=*)
                PROFILE="${1#*=}"
                ;;
            --session-dir=*)
                SESSION_DIR="${1#*=}"

                case $SESSION_DIR in
                    /*) ;;
                    *)  SESSION_DIR="$PWD/$SESSION_DIR"
                esac
                ;;
            --download-dir=*)
                DOWNLOAD_DIR="${1#*=}"

                case $DOWNLOAD_DIR in
                    /*) ;;
                    *)  DOWNLOAD_DIR="$PWD/$DOWNLOAD_DIR"
                esac
                ;;
            --prefix=*)
                PACKAGE_INSTALL_DIR="${1#*=}"

                case $PACKAGE_INSTALL_DIR in
                    /*) ;;
                    *)  PACKAGE_INSTALL_DIR="$PWD/$PACKAGE_INSTALL_DIR"
                esac
                ;;
            -j) shift
                isInteger "$1" || abort 1 '-j <N>, <N> must be an integer.'
                BUILD_NJOBS="$1"
                ;;
            -K) REQUEST_TO_KEEP_SESSION_DIR=1 ;;

            -*) abort 1 "unrecognized option: $1"
                ;;
            *)  SPECIFIED_PACKAGE_LIST="$SPECIFIED_PACKAGE_LIST $1"
        esac
        shift
    done

    #########################################################################################

    : ${PROFILE:=release}
    : ${ENABLE_LTO:=1}

    : ${SESSION_DIR:="$HOME/.xbuilder/run/$$"}
    : ${DOWNLOAD_DIR:="$HOME/.xbuilder/downloads"}
    : ${PACKAGE_INSTALL_DIR:="$HOME/.xbuilder/installed/perl"}

    #########################################################################################

    NATIVE_PLATFORM_TYPE="$(uname -s | tr A-Z a-z)"
    NATIVE_PLATFORM_ARCH="$(uname -m)"

    #########################################################################################

    if [ -z "$BUILD_NJOBS" ] ; then
        if [ "$NATIVE_PLATFORM_TYPE" = darwin ] ; then
            NATIVE_PLATFORM_NCPU="$(sysctl -n machdep.cpu.thread_count)"
        else
            NATIVE_PLATFORM_NCPU="$(nproc)"
        fi

        BUILD_NJOBS="$NATIVE_PLATFORM_NCPU"
    fi

    #########################################################################################

    if [ "$LOG_LEVEL" = 0 ] ; then
        exec 1>/dev/null
        exec 2>&1
    else
        if [ -z "$LOG_LEVEL" ] ; then
            LOG_LEVEL=1
        fi
    fi

    #########################################################################################

    FETCH_TOOL="$(command -v curl || command -v wget || command -v axel || command -v aria2c)" || abort 1 'none of curl, wget, axel, aria2c command was found.'

    TAR="$(command -v bsdtar || command -v gtar || command -v tar)" || abort 1 'none of bsdtar, gtar, tar command was found.'

    GMAKE="$(command -v gmake || command -v make)" || abort 1 'command not found: gmake'

    #########################################################################################

    unset CC_ARGS
    unset PP_ARGS
    unset LD_ARGS
    unset SYSROOT

    if [ "$NATIVE_PLATFORM_TYPE" = darwin ] ; then
        [ -z "$CC"      ] &&      CC="$(xcrun --sdk macosx --find clang)"
        [ -z "$LD"      ] &&      LD="$(xcrun --sdk macosx --find ld)"
        [ -z "$AR"      ] &&      AR="$(xcrun --sdk macosx --find ar)"
        [ -z "$RANLIB"  ] &&  RANLIB="$(xcrun --sdk macosx --find ranlib)"
        [ -z "$SYSROOT" ] && SYSROOT="$(xcrun --sdk macosx --show-sdk-path)"

        [ -z "$MACOSX_DEPLOYMENT_TARGET" ] && {
            NATIVE_PLATFORM_VERS="$(sw_vers -productVersion)"
            MACOSX_DEPLOYMENT_TARGET="${NATIVE_PLATFORM_VERS%.*}"
        }

        install -d "$SESSION_DIR"

        WRAPPER_CC="$SESSION_DIR/wrapper-cc"

        tee "$WRAPPER_CC" <<EOF
#!/bin/sh
exec $CC -isysroot $SYSROOT -mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET -arch $NATIVE_PLATFORM_ARCH -Qunused-arguments "\$@"
EOF
        chmod +x "$WRAPPER_CC"
        export CC="$WRAPPER_CC"
    else
        [ -z "$CC" ] && {
             CC="$(command -v clang || command -v gcc || command -v cc)" || abort 1 'C Compiler not found.'
        }

        [ -z "$LD" ] && {
            LD="$(command -v ld)" || abort 1 'command not found: ld'
        }

        [ -z "$AR" ] && {
            AR="$(command -v ar)" || abort 1 'command not found: ar'
        }

        [ -z "$RANLIB" ] && {
            RANLIB="$(command -v ranlib)" || abort 1 'command not found: ranlib'
        }

        # https://gcc.gnu.org/onlinedocs/gcc/Link-Options.html
        LD_ARGS='-Wl,--as-needed'
    fi

    #########################################################################################

    CC_ARGS='-fPIC'

    CPP="$CC -E"

    #########################################################################################

    [ "$DEBUG_CC" = 1 ] && CC_ARGS="$CC_ARGS -v"
    [ "$DEBUG_LD" = 1 ] && LD_ARGS="$LD_ARGS -Wl,-v"

    case $PROFILE in
        debug)
            CC_ARGS="$CC_ARGS -O0 -g"
            ;;
        release)
            CC_ARGS="$CC_ARGS -Os"

            if [ "$ENABLE_LTO" = 1 ] ; then
                LD_ARGS="$LD_ARGS -flto"
            fi

            if [ "$NATIVE_PLATFORM_TYPE" = darwin ] ; then
                LD_ARGS="$LD_ARGS -Wl,-S"
            else
                LD_ARGS="$LD_ARGS -Wl,-s"
            fi
    esac

    case $NATIVE_PLATFORM_TYPE in
         netbsd) LD_ARGS="$LD_ARGS -lpthread" ;;
        openbsd) LD_ARGS="$LD_ARGS -lpthread" ;;
    esac

    #########################################################################################

    if [ -z "$CFLAGS" ] ; then
        CFLAGS="$CC_ARGS"
    else
        CFLAGS="$CC_ARGS $CFLAGS"
    fi

    if [ -z "$CPPFLAGS" ] ; then
        CPPFLAGS="$PP_ARGS"
    else
        CPPFLAGS="$PP_ARGS $CPPFLAGS"
    fi

    if [ -z "$LDFLAGS" ] ; then
        LDFLAGS="$LD_ARGS"
    else
        LDFLAGS="$LD_ARGS $LDFLAGS"
    fi

    #########################################################################################

    for TOOL in CC CPP AR RANLIB LD CFLAGS CPPFLAGS LDFLAGS
    do
        export "${TOOL}"
    done

    #########################################################################################

    unset PKG_CONFIG_LIBDIR
    unset PKG_CONFIG_PATH
    unset PKG_CONFIG
    unset ACLOCAL_PATH

    unset LIBS

    # autoreconf --help

    unset AUTOCONF
    unset AUTOHEADER
    unset AUTOM4TE
    unset AUTOMAKE
    unset AUTOPOINT
    unset ACLOCAL
    unset GTKDOCIZE
    unset INTLTOOLIZE
    unset LIBTOOLIZE
    unset M4
    unset MAKE

    # https://stackoverflow.com/questions/18476490/what-is-purpose-of-target-arch-variable-in-makefiles
    unset TARGET_ARCH

    # https://keith.github.io/xcode-man-pages/xcrun.1.html
    unset SDKROOT

    unset PERL5LIB
}

############################################################################

help() {
    printf '%b\n' "\
${COLOR_GREEN}A self-contained and relocatable Perl distribution builder.${COLOR_OFF}

${COLOR_GREEN}$ARG0 --help${COLOR_OFF}
${COLOR_GREEN}$ARG0 -h${COLOR_OFF}
    show help of this command.

${COLOR_GREEN}$ARG0 version${COLOR_OFF}
    show version of perl.

${COLOR_GREEN}$ARG0 info${COLOR_OFF}
    show information of perl.

${COLOR_GREEN}$ARG0 install [OPTIONS]${COLOR_OFF}
    install the perl package.

    Influential environment variables: CC, AR, RANLIB, CFLAGS, CPPFLAGS, LDFLAGS

    OPTIONS:
        ${COLOR_BLUE}--prefix=<DIR>${COLOR_OFF}
            specify where to be installed into.

        ${COLOR_BLUE}--session-dir=<DIR>${COLOR_OFF}
            specify the session directory.

        ${COLOR_BLUE}--download-dir=<DIR>${COLOR_OFF}
            specify the download directory.

        ${COLOR_BLUE}--profile=<debug|release>${COLOR_OFF}
            specify the build profile.

            debug:
                  CFLAGS: -O0 -g

            release:
                  CFLAGS: -Os
                CPPFLAGS: -DNDEBUG
                 LDFLAGS: -flto -Wl,-s

        ${COLOR_BLUE}-j <N>${COLOR_OFF}
            specify the number of jobs you can run in parallel.

        ${COLOR_BLUE}-K${COLOR_OFF}
            keep the session directory even if this packages are successfully installed.

        ${COLOR_BLUE}-q${COLOR_OFF}
            silent mode. no any messages will be output to terminal.

        ${COLOR_BLUE}-v${COLOR_OFF}
            verbose mode. many messages will be output to terminal.

        ${COLOR_BLUE}-x${COLOR_OFF}
            debug current running shell.

        ${COLOR_BLUE}-v-env${COLOR_OFF}
            show all environment variables before starting to build.

        ${COLOR_BLUE}-v-http${COLOR_OFF}
            show http request/response.

        ${COLOR_BLUE}-v-gmake${COLOR_OFF}
            pass V=1 argument to gmake command.

        ${COLOR_BLUE}-v-cc${COLOR_OFF}
            pass -v argument to the C/C++ compiler.

        ${COLOR_BLUE}-v-ld${COLOR_OFF}
            pass -v argument to the linker.
"
}

############################################################################

case $1 in
    ''|--help|-h)
        help
        ;;
    version)
        package_info_unset
        package_info_perl

        PACKAGE_SRC_FILENAME="${PACKAGE_SRC_URI##*/}"
        PACKAGE_SRC_FILENAME_PREFIX="${PACKAGE_SRC_FILENAME%.tar.*}"
        PACKAGE_VERSION="${PACKAGE_SRC_FILENAME_PREFIX##*-}"

        printf '%s\n' "$PACKAGE_VERSION"
        ;;
    info)
        package_info_unset
        package_info_perl

        cat <<EOF
src-url: $PACKAGE_SRC_URL
src-sha: $PACKAGE_SRC_SHA
EOF
        ;;
    install)
        shift

        inspect_install_arguments "$@"

        install_the_given_package perl

        if [ "$REQUEST_TO_KEEP_SESSION_DIR" != 1 ] ; then
            rm -rf "$SESSION_DIR"
        fi
        ;;
    *)  abort 1 "unrecognized argument: $1"
esac
