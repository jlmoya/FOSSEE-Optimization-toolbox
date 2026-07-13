#!/bin/bash
# build-bonmin.sh - build COIN-OR Bonmin from source for the FOSSEE Optimization
# Toolbox Phase 2 (integer nonlinear: fot_intfmincon / fot_intfminunc /
# fot_intfminbnd / fot_intquadprog).
#
# Bonmin is not on Homebrew, so we build it against the Homebrew COIN stack and
# install it to ~/.local/bonmin, where build_macos.sce auto-detects it via pkg-config.
#
# Prereqs:  brew install ipopt clp cbc ampl-asl
set -euo pipefail

BONMIN_VER=1.8.9
PREFIX="$HOME/.local/bonmin"
WORK="$(mktemp -d)"

export PKG_CONFIG_PATH="/opt/homebrew/lib/pkgconfig:/opt/homebrew/opt/clp/lib/pkgconfig:/opt/homebrew/opt/cbc/lib/pkgconfig:/opt/homebrew/opt/osi/lib/pkgconfig:/opt/homebrew/opt/coinutils/lib/pkgconfig:/opt/homebrew/opt/cgl/lib/pkgconfig:/opt/homebrew/opt/ipopt/lib/pkgconfig"

cd "$WORK"
echo "Fetching Bonmin $BONMIN_VER ..."
curl -fsSL -o bonmin.tar.gz "https://github.com/coin-or/Bonmin/archive/refs/tags/releases/${BONMIN_VER}.tar.gz"
tar xf bonmin.tar.gz
cd "Bonmin-releases-${BONMIN_VER}"

# Configure against the Homebrew COIN deps. The AMPL interface (which we don't use, but
# which is built unconditionally) needs the ASL headers/lib (Homebrew ampl-asl) plus
# Ipopt's AMPL wrapper for its Ipopt::Ampl* symbols - otherwise the build stops there.
./configure --prefix="$PREFIX" --disable-dependency-tracking --without-blas --without-lapack \
    --with-asl-incdir="/opt/homebrew/opt/ampl-asl/include/asl" \
    --with-asl-lib="-L/opt/homebrew/opt/ampl-asl/lib -lasl -L/opt/homebrew/opt/ipopt/lib -lipoptamplinterface" \
    CXXFLAGS="-w -I/opt/homebrew/opt/ampl-asl/include/asl"

make -j"$(sysctl -n hw.ncpu)"
make install

# make install keeps each dylib's build-time install_name; retarget it to the final
# prefix so anything linking -lbonmin records a stable, reboot-proof path.
for real in "$PREFIX"/lib/libbonmin*.4.8.9.dylib; do
    install_name_tool -id "$PREFIX/lib/$(basename "$real")" "$real"
done

# The -id above only fixes each dylib's OWN name. Inter-library dependencies
# (LC_LOAD_DYLIB) can still carry a build-time prefix -- libbonminampl links
# libbonmin, and a stale /tmp path there is a time bomb: it survives until the
# next reboot wipes /tmp, then every dlopen of the toolbox fails. Rewrite any
# libbonmin* dependency that does not already live in $PREFIX/lib.
for real in "$PREFIX"/lib/libbonmin*.4.8.9.dylib; do
    otool -L "$real" | tail -n +2 | awk '{print $1}' | while read -r dep; do
        case "$dep" in
            */libbonmin*.dylib)
                if [ "$(dirname "$dep")" != "$PREFIX/lib" ]; then
                    install_name_tool -change "$dep" "$PREFIX/lib/$(basename "$dep")" "$real"
                fi
                ;;
        esac
    done
done

# Fail loudly rather than ship a dylib that only works until the next reboot.
if otool -L "$PREFIX"/lib/libbonmin*.dylib | grep -q '/tmp/'; then
    echo "ERROR: a bonmin dylib still references /tmp after relocation:" >&2
    otool -L "$PREFIX"/lib/libbonmin*.dylib | grep '/tmp/' >&2
    exit 1
fi

rm -rf "$WORK"
echo "Bonmin $BONMIN_VER installed to $PREFIX - rebuild the toolbox with build_macos.sce for Phase 2."
