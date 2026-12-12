# Source me (do not execute): . ./xc-env.sh
# Cross-compile throwaway test programs with the toolchain already built in
# build/tmp, with no SDK and nothing added to the image. Run from redboot/.
# Creates build/xc/ (sysroot + tool symlinks) on first use; build/ is ignored.
_SC="$PWD/build/tmp/sysroots-components"
_XC="$PWD/build/xc"
_T=arm-poky-linux-musleabi
if [ ! -d "$_SC/x86_64/gcc-cross-arm" ]; then
    echo "xc-env: run from redboot/ after building (gcc-cross-arm missing)" >&2
    return 1
fi
if [ ! -d "$_XC/sysroot" ]; then
    mkdir -p "$_XC/sysroot" "$_XC/bin"
    for c in musl linux-libc-headers libgcc gcc-runtime; do
        cp -a "$_SC/armv4/$c/." "$_XC/sysroot/"
    done
    # gcc runs plain "as" and "ld"; the build only ships prefixed names
    for f in "$_SC"/x86_64/binutils-cross-arm/usr/bin/$_T/$_T-*; do
        ln -sf "$f" "$_XC/bin/$(basename "$f")"
        ln -sf "$f" "$_XC/bin/$(basename "$f" | sed "s/^$_T-//")"
    done
    for f in "$_SC"/x86_64/gcc-cross-arm/usr/bin/$_T/$_T-*; do
        ln -sf "$f" "$_XC/bin/$(basename "$f")"
    done
fi
export PATH="$_XC/bin:$PATH"
export CROSS_COMPILE=$_T-
# Same tune as the image (ep930x: armv4t machine, armv4 ARM-mode code)
export CC="$_T-gcc -march=armv4 -marm -O2 --sysroot=$_XC/sysroot"
export QEMU_LD_PREFIX="$_XC/sysroot"
unset _SC _XC _T
