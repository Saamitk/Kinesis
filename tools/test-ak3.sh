#!/usr/bin/env bash
# Verify an AnyKernel3 installer tree (or the zip built from it) before it is
# published.  Catches the classic "aborts on every recovery" packaging bugs:
# missing META-INF installer, missing tools, missing kernel image, an
# anykernel.sh that still checks for upstream device names, ...
#
# Usage: tools/test-ak3.sh <ak3-dir> [zip-name]
set -euo pipefail

AK3=${1:?usage: test-ak3.sh <ak3-dir> [zip]}
ZIP=${2:-}
fail=0

err() { printf '  !! %s\n' "$*" >&2; fail=1; }
ok()  { printf '  ok %s\n' "$*"; }
log() { printf '==> %s\n' "$*"; }

check_file() { [ -s "$AK3/$1" ] && ok "$1" || err "$1 missing or empty"; }
check_exec() { [ -x "$AK3/$1" ] && ok "$1 (+x)" || err "$1 not executable"; }

log "installer layout"
for f in \
  META-INF/com/google/android/update-binary \
  META-INF/com/google/android/updater-script \
  anykernel.sh \
  tools/ak3-core.sh \
  tools/busybox \
  tools/magiskboot
do
  check_file "$f"
done
check_exec META-INF/com/google/android/update-binary

log "kernel payload"
if ls "$AK3"/Image* >/dev/null 2>&1; then
  ok "Image present: $(cd "$AK3" && ls Image*)"
else
  err "no Image* in installer root"
fi
# Image.gz must be a real gzip stream, not an empty placeholder
img=$(cd "$AK3" && ls Image* 2>/dev/null | head -1 || true)
if [ -n "$img" ] && [ "${img##*.}" = "gz" ]; then
  magic=$(od -An -tx1 -N2 "$AK3/$img" | tr -d ' \n')
  [ "$magic" = "1f8b" ] && ok "$img is gzip" || err "$img is not a gzip stream ($magic)"
fi

log "anykernel.sh"
if grep -q '^do.devicecheck=1' "$AK3/anykernel.sh"; then
  for dev in miatoll curtana excalibur joyeuse gram; do
    grep -q "device.name[0-9]*=$dev" "$AK3/anykernel.sh" \
      && ok "device $dev" || err "device name $dev not listed"
  done
else
  ok "device check disabled"
fi
grep -q '^kernel.string=Kinesis' "$AK3/anykernel.sh" || err "kernel.string not branded"
grep -q 'tools/ak3-core.sh' "$AK3/anykernel.sh" || err "ak3-core.sh not sourced"
grep -q 'flash_boot' "$AK3/anykernel.sh" || err "anykernel.sh never calls flash_boot"
# upstream's example installer patches maguro/tuna ramdisks; make sure none of
# that leaked into our copy
if grep -qE 'tuna|maguro|toro|flo|hammerhead' "$AK3/anykernel.sh"; then
  err "anykernel.sh still contains upstream (maguro/tuna) ramdisk edits"
else
  ok "no upstream ramdisk edits"
fi

if [ -n "$ZIP" ]; then
  log "zip $ZIP"
  [ -s "$ZIP" ] || err "$ZIP missing or empty"
  if unzip -l "$ZIP" >/dev/null 2>&1; then
    # read the entry list once; `unzip -l` pads long names onto the next line,
    # so match the raw listing instead of grepping the formatted table
    entries=$(unzip -Z1 "$ZIP")
    for f in META-INF/com/google/android/update-binary \
             META-INF/com/google/android/updater-script anykernel.sh tools/ak3-core.sh; do
      printf '%s\n' "$entries" | grep -qx "$f" && ok "zip: $f" || err "zip: $f missing"
    done
    printf '%s\n' "$entries" | grep -qE '^Image' && ok "zip: kernel image" || err "zip: kernel image missing"
  else
    err "$ZIP is not a readable zip"
  fi
fi

[ "$fail" = "0" ] || { printf '!! AnyKernel3 verification failed\n' >&2; exit 1; }
printf '==> AnyKernel3 verification passed\n'
