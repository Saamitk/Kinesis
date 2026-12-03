#!/usr/bin/env bash
# Kinesis - miatoll (Redmi Note 9S/9 Pro/9 Pro Max/POCO M2 Pro, sm6250) kernel builder
#
#   Linux 4.14.357-openela
#   BakaSU (Baka-SU/BakaSU, non-GKI legacy driver) + SuSFS v2.4.0 + NoMount
#
# Usage:
#   ./build.sh [-c|--clean] [--no-zip] [--llvm <rXXXXXX>] [--quick] [--jobs N]
#
# Environment overrides:
#   DEFCONFIG   (default: vendor/xiaomi/miatoll_defconfig)
#   LLVM_VER    AOSP clang revision (default: r596125, clang 22.0.2)
#   LLVM_DIR    use an already extracted clang instead of downloading one
#   JOBS        parallel make jobs
#   KEEP_GOING  1 => pass -k to make
#   QUICK       all|susfs|ak3 (see --quick)
set -euo pipefail

TOP=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
cd "$TOP"

DEFCONFIG=${DEFCONFIG:-vendor/xiaomi/miatoll_defconfig}
ARCH=${ARCH:-arm64}
LLVM_VER=${LLVM_VER:-r596125}
LLVM_DIR=${LLVM_DIR:-$TOP/toolchains/clang-$LLVM_VER}
JOBS=${JOBS:-$(nproc --all)}
BUILD_ZIP=1
QUICK=${QUICK:-0}

# clang 22 is much stricter than the clang this 2019 vendor tree was written
# against; keep the usual 4.14 error promotions from breaking the build.
KCFLAGS=${KCFLAGS:--Wno-error=unknown-warning-option -Wno-error=implicit-int \
-Wno-error=implicit-function-declaration -Wno-error=strict-prototypes \
-Wno-error=incompatible-pointer-types -Wno-error=designated-init \
-Wno-error=date-time -Wno-error=return-mismatch -Wno-error=int-conversion \
-Wno-error=enum-conversion -Wno-error=unused-but-set-variable}

export ARCH
export KBUILD_BUILD_HOST=${KBUILD_BUILD_HOST:-kinesis}
export KBUILD_BUILD_USER=${KBUILD_BUILD_USER:-saamrox}
export LC_ALL=C

while [ $# -gt 0 ]; do
  case "$1" in
    -c|--clean)  rm -rf "$TOP/out"; shift ;;
    --no-zip)    BUILD_ZIP=0; shift ;;
    --llvm)      LLVM_VER="$2"; LLVM_DIR="$TOP/toolchains/clang-$2"; shift 2 ;;
    --jobs)      JOBS="$2"; shift 2 ;;
    --quick)     QUICK="${2:-all}"; shift 2 ;;
    -h|--help)   sed -n '2,20p' "$0"; exit 0 ;;
    *)           echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

log() { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m!!\033[0m %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------------------
# toolchain
# ---------------------------------------------------------------------------
get_clang() {
  [ -x "$LLVM_DIR/bin/clang" ] && return 0
  mkdir -p "$TOP/toolchains"
  local tmp="$TOP/toolchains/clang-$LLVM_VER.tar.gz"
  log "downloading AOSP clang $LLVM_VER"
  local urls=(
    "https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/master/clang-$LLVM_VER.tar.gz"
    "https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/main/clang-$LLVM_VER.tar.gz"
    "https://github.com/jaymvictorino/clang-$LLVM_VER-mirror/releases/download/v0.0.1/linux-x86-refs-heads-mirror-goog-main-llvm-toolchain-source-clang-$LLVM_VER.tar.gz"
  )
  local url
  for url in "${urls[@]}"; do
    if curl -fL --retry 3 --retry-delay 5 --connect-timeout 30 -o "$tmp" "$url" \
         && tar -tzf "$tmp" >/dev/null 2>&1; then
      break
    fi
    rm -f "$tmp"
  done
  [ -s "$tmp" ] || die "could not fetch clang $LLVM_VER"
  mkdir -p "$LLVM_DIR"
  tar -xzf "$tmp" -C "$LLVM_DIR"
  rm -f "$tmp"
}

get_clang
export PATH="$LLVM_DIR/bin:$PATH"
if ! clang --version >/dev/null 2>&1; then
  # some AOSP clang builds still link against libtinfo.so.5
  mkdir -p "$TOP/toolchains/shim"
  local_tinfo=$(ls /lib/x86_64-linux-gnu/libtinfo.so.6 \
                   /usr/lib/x86_64-linux-gnu/libtinfo.so.6 2>/dev/null | head -1 || true)
  [ -n "$local_tinfo" ] && ln -sf "$local_tinfo" "$TOP/toolchains/shim/libtinfo.so.5"
  export LD_LIBRARY_PATH="$TOP/toolchains/shim:${LD_LIBRARY_PATH:-}"
fi
clang --version | head -2
command -v ld.lld >/dev/null || die "ld.lld is missing from $LLVM_DIR"

MAKEARGS=(-j"$JOBS" O=out ARCH=$ARCH
  LLVM=1 LLVM_IAS=1
  CC=clang CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-gnu-
  LD=ld.lld AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump
  READELF=llvm-readelf STRIP=llvm-strip SIZE=llvm-size
  HOSTCC=clang HOSTCXX=clang++ HOSTLD=ld.lld HOSTAR=llvm-ar
  KCFLAGS="$KCFLAGS")
[ "${KEEP_GOING:-0}" = "1" ] && MAKEARGS+=(-k)

# ---------------------------------------------------------------------------
# pre-flight: BakaSU needs a git checkout to derive its version code, and the
# static checks catch a broken integration before we spend 20 minutes building
# ---------------------------------------------------------------------------
bash "$TOP/tools/prepare-kernelsu-git.sh"
bash "$TOP/tools/check-integration.sh" "$TOP"

# ---------------------------------------------------------------------------
# configure
# ---------------------------------------------------------------------------
log "configuring $DEFCONFIG"
mkdir -p out
make "${MAKEARGS[@]}" "$DEFCONFIG" >/dev/null
make "${MAKEARGS[@]}" olddefconfig >/dev/null

# Guard rails: everything below has to end up enabled, or the kernel boots
# without root and without SUSFS.
required_cfg=(
  CONFIG_KSU=y
  CONFIG_KSU_SUSFS=y
  CONFIG_KSU_SUSFS_SUS_PATH=y
  CONFIG_KSU_SUSFS_SUS_MOUNT=y
  CONFIG_KSU_SUSFS_OPEN_REDIRECT=y
  CONFIG_NOMOUNT=y
  CONFIG_KEYS=y
  CONFIG_KALLSYMS_ALL=y
  CONFIG_THREAD_INFO_IN_TASK=y
)
for c in "${required_cfg[@]}"; do
  grep -qx "$c" out/.config || die "$c is not enabled in out/.config"
done
#
# Chrome / app-zygote fix.  Android's native app zygote (used by every
# Chromium renderer) lives on cgroup v2 + the task freezer; if the v2 freezer
# is missing, has a spurious state transition, or the kernel does not advertise
# CAP_CHECKPOINT_RESTORE, the app zygote child aborts during capability
# bounding-set drop and system_server retries in a tight loop - the whole
# device stops launching apps after Chrome updates itself (it restarts its
# renderers on a new Chrome version).
cfg_from=$(make -s kernelversion)
if [ "$(echo "$cfg_from" | cut -d. -f1-2)" = "4.14" ]; then
  grep -q "cgroup_leave_frozen(false)" kernel/signal.c \
    || die "cgroup v2 freezer fix missing from kernel/signal.c"
  grep -q "CAP_CHECKPOINT_RESTORE" include/uapi/linux/capability.h \
    || die "CAP_CHECKPOINT_RESTORE missing from include/uapi/linux/capability.h"
fi

# ---------------------------------------------------------------------------
# quick targeted checks (used by CI so a broken iteration fails in ~1 min)
# ---------------------------------------------------------------------------
if [ "$QUICK" != "0" ]; then
  log "quick check: prepare + generated headers"
  make "${MAKEARGS[@]}" prepare
  make "${MAKEARGS[@]}" init/version.o

  # security/selinux generates flask.h/av_permissions.h, which the KernelSU
  # driver includes, so it has to built before drivers/kernelsu.
  make "${MAKEARGS[@]}" security/selinux/avc.o

  case "$QUICK" in
    ak3)
      log "quick check: AnyKernel3 installer"
      bash tools/test-ak3.sh "$TOP"
      log "quick check passed"
      exit 0
      ;;
  esac

  log "quick check: root stack + freezer fix objects"
  # NB: the driver has to be built through its directory; there is no rule for
  # drivers/kernelsu/kernelsu.o (kernelsu-y is only expanded inside src/).
  make "${MAKEARGS[@]}" fs/susfs.o fs/nomount/nomount.o
  make "${MAKEARGS[@]}" drivers/kernelsu/
  make "${MAKEARGS[@]}" kernel/signal.o kernel/cgroup/freezer.o kernel/cgroup/cgroup.o
  log "quick check passed"
  exit 0
fi

# ---------------------------------------------------------------------------
# build
# ---------------------------------------------------------------------------
log "pre-building generated SELinux headers"
make "${MAKEARGS[@]}" security/selinux/avc.o

log "building kernel image ($JOBS jobs, $(clang --version | head -1))"
make "${MAKEARGS[@]}" Image.gz

KIMG=out/arch/arm64/boot/Image.gz
[ -s "$KIMG" ] || die "kernel image $KIMG was not produced"
log "kernel image: $KIMG ($(du -h "$KIMG" | cut -f1))"

# ---------------------------------------------------------------------------
# package AnyKernel3
# ---------------------------------------------------------------------------
[ "$BUILD_ZIP" = "1" ] || { log "skipping zip (--no-zip)"; exit 0; }

STAMP=$(date -u +"%Y%m%d")
KVER=$(make -s kernelversion)
ZIP="Kinesis-miatoll-BakaSU-${KVER}-${STAMP}.zip"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

cp -a "$TOP/AnyKernel3" "$WORK/ak3"
cp "$KIMG" "$WORK/ak3/Image.gz"
sed -i "s|^kernel.string=.*|kernel.string=Kinesis ${KVER} (miatoll) - BakaSU + SuSFS + NoMount|" \
  "$WORK/ak3/anykernel.sh"
{
  echo "Kinesis ${KVER} - miatoll (atoll / sm6250)"
  echo "$(clang --version | head -1 | sed 's/ (.*//') + ld.lld"
  echo "BakaSU + SuSFS v2.4.0 + NoMount"
  echo "built $(date -u +%Y-%m-%dT%H:%MZ) by ${KBUILD_BUILD_USER}"
} > "$WORK/ak3/version"

( cd "$WORK/ak3" && zip -qr9 "$TOP/$ZIP" . )

# sanity check the installer we just produced
bash "$TOP/tools/test-ak3.sh" "$WORK/ak3" "$ZIP"

sha256sum "$ZIP" > "$ZIP.sha256sum"
log "flashable zip: $ZIP ($(du -h "$ZIP" | cut -f1))"
log "sha256: $(cut -d' ' -f1 "$ZIP.sha256sum")"
