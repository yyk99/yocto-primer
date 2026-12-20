#!/bin/bash
# Size report for the ep930x images in build/tmp/deploy/images/$MACHINE
# (MACHINE=ep930x by default; ep930x-qemu shares the userland).
# Run from redboot/:  benchmarks/size-report.sh > benchmarks/baseline-<name>.txt
# Prints the image sizes and, for the binaries listed below, the file size
# and the .text size (bytes). Needs `size` from binutils (host).
set -eu
MACHINE=${MACHINE:-ep930x}
DEPLOY=${DEPLOY:-build/tmp/deploy/images/$MACHINE}
BINS="bin/busybox.nosuid usr/sbin/dropbear lib/ld-musl-arm.so.1
usr/lib/liblvgl.so.9.0.0 usr/lib/liblvgl_examples.so.9.0.0
usr/lib/liblvgl_demos.so.9.0.0 usr/lib/libvncserver.so.0.9.14
usr/lib/liblvgl_thorvg.so.9.0.0 usr/bin/lvgl-clock usr/bin/lvgl-vnc
usr/bin/lvgl-15-puzzle usr/bin/benchmark-arm usr/bin/benchmark-thumb"

echo "date:      $(date -u +%F)"
echo "git:       $(git rev-parse --short HEAD) $(git diff --quiet -- meta-ep930x || echo '(meta-ep930x modified)')"
echo "ARM_INSTRUCTION_SET: $(grep -h '^ARM_INSTRUCTION_SET' meta-ep930x/conf/distro/ep930x.conf || echo 'not set (ARM)')"
echo
echo "== kernel (zImage + appended DTB)"
stat -L -c '%s %n' "$DEPLOY/zImage-ep9301-olimex.dtb.bin" 2>/dev/null || stat -L -c '%s %n' "$DEPLOY/zImage"

for img in ep930x-image ep930x-lvgl-image; do
  tgz="$DEPLOY/$img-$MACHINE.rootfs.tar.gz"
  [ -e "$tgz" ] || { echo; echo "== $img: no $tgz"; continue; }
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  tar -xzf "$tgz" -C "$tmp"
  echo
  echo "== $img"
  echo "tar.gz bytes:    $(stat -L -c %s "$tgz")"
  echo "rootfs bytes:    $(du -sb "$tmp" | cut -f1)"
  printf '%-40s %10s %10s\n' binary file .text
  for b in $BINS; do
    [ -f "$tmp/$b" ] || continue
    printf '%-40s %10s %10s\n' "$b" "$(stat -L -c %s "$tmp/$b")" \
      "$(size -A "$tmp/$b" 2>/dev/null | awk '$1==".text"{print $2}')"
  done
  rm -rf "$tmp"
done
