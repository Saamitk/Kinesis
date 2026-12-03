#!/usr/bin/env bash
# Static integration checks for Kinesis.
#
# Everything here is grep-level verification that the root stack (BakaSU +
# SuSFS + NoMount) and the Android/Chrome app-zygote fix are actually wired
# into the tree.  It runs in seconds, before we spend 20 minutes on a build,
# and catches the mistakes that only show up as a build error or - worse - as
# a kernel that boots without root.
#
# Usage: tools/check-integration.sh [kernel-root]
set -uo pipefail

TOP=${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
cd "$TOP"

fail=0
section() { printf '\n\033[1m== %s\033[0m\n' "$*"; }
ok()   { printf '  \033[32mok\033[0m   %s\n' "$*"; }
bad()  { printf '  \033[31mFAIL\033[0m %s\n' "$*"; fail=1; }

# grep -q helper: require <pattern> in <file>
need() {  # need <file> <fixed-string> [label]
  if grep -qF -- "$2" "$1" 2>/dev/null; then ok "${3:-$1: $2}"; else bad "${3:-$1 missing '$2'}"; fi
}
needn() { # negated
  if grep -qF -- "$2" "$1" 2>/dev/null; then bad "${3:-$1 still contains '$2'}"; else ok "${3:-$1 clean of '$2'}"; fi
}

section "tree layout"
for f in KernelSU/kernel/Kbuild KernelSU/kernel/Kconfig \
         drivers/kernelsu drivers/Makefile drivers/Kconfig \
         fs/susfs.c fs/nomount/nomount.c fs/nomount/Kconfig fs/Makefile fs/Kconfig \
         include/linux/susfs.h include/linux/susfs_def.h \
         AnyKernel3/anykernel.sh AnyKernel3/tools/ak3-core.sh \
         AnyKernel3/META-INF/com/google/android/update-binary; do
  [ -e "$f" ] && ok "$f" || bad "$f missing"
done
[ -L drivers/kernelsu ] && [ -e drivers/kernelsu/Kbuild ] \
  && ok "drivers/kernelsu -> KernelSU/kernel" || bad "drivers/kernelsu symlink broken"
need drivers/Makefile 'obj-$(CONFIG_KSU) += kernelsu/'
need drivers/Kconfig 'source "drivers/kernelsu/Kconfig"'
need fs/Makefile 'obj-$(CONFIG_NOMOUNT) += nomount/'
need fs/Kconfig 'source "fs/nomount/Kconfig"'
need fs/Makefile 'obj-$(CONFIG_KSU_SUSFS) += susfs.o'

section "BakaSU kernel driver"
supver=$(sed -n 's/^#define SUSFS_VERSION "\(.*\)"/\1/p' include/linux/susfs.h | head -1)
[ -n "$supver" ] && ok "SuSFS $supver" || bad "SUSFS_VERSION not found"
[ "$supver" = "v2.4.0" ] && ok "SuSFS is the current release (v2.4.0)" \
  || printf '  ..   SuSFS %s differs from the v2.4.0 baseline\n' "$supver"
need KernelSU/kernel/Kbuild 'REPO_NAME := BakaSU'
need KernelSU/kernel/Kbuild 'CONFIG_KSU_SUSFS'
need KernelSU/kernel/tools/inline_hook_check.mk 'ksu_handle_sys_reboot'

section "hooks BakaSU requires (inline / SuSFS mode, non-GKI 4.14)"
need fs/exec.c          'ksu_handle_execveat'
need fs/open.c          'ksu_handle_faccessat'
need fs/read_write.c    'ksu_handle_sys_read'
need fs/stat.c          'ksu_handle_stat'
need fs/stat.c          'ksu_handle_vfs_fstat'
need kernel/reboot.c    'ksu_handle_sys_reboot'
need drivers/input/input.c 'ksu_handle_input_handle_event'
need kernel/sys.c       'ksu_handle_setresuid'
need fs/namei.c         'int filename_lookup(int dfd, struct filename *name' \
                        'fs/namei.c: filename_lookup exported for SUSFS'

section "hooks BakaSU refuses (stale SuSFS backports)"
for h in ksu_vfs_read_hook ksu_input_hook ksu_execveat_hook ksu_init_rc_hook; do
  needn fs/read_write.c   "$h"
  needn fs/exec.c         "$h"
  needn drivers/input/input.c "$h"
done

section "Chrome / app-zygote (native zygote) fix"
# Android spawns every Chromium renderer through the *native app zygote*; its
# child aborts while dropping the capability bounding set if the kernel does
# not know CAP_CHECKPOINT_RESTORE, and the task freezer + cgroup creation have
# to behave.  Symptom when broken: after Chrome updates itself, no app opens.
need include/uapi/linux/capability.h 'CAP_CHECKPOINT_RESTORE' \
     'capability: CAP_CHECKPOINT_RESTORE advertised (bounding-set drop)'
need kernel/signal.c 'cgroup_leave_frozen(false)' \
     'cgroup v2 freezer: no spurious unfreeze on task wakeup'
need kernel/cgroup/freezer.c 'JOBCTL_TRAP_FREEZE' \
     'cgroup v2 freezer: re-arm trap while still freezing'
need kernel/cgroup/freezer.c 'cgroup_enter_frozen' \
     'cgroup v2 freezer: cgroup_enter_frozen present'
need kernel/cgroup/cgroup.c 'set_bit(CGRP_FREEZE, &cgrp->flags)' \
     'cgroup v2 freezer: frozen state inherited by new cgroups'
need kernel/signal.c 'cgroup_enter_frozen()' 'ptrace_stop freezer accounting'
needn kernel/cgroup/cgroup.c 'cgroup_freezer_frozen_exit' \
     'cgroup freezer: dead exit hook removed'

section "defconfig"
D=arch/arm64/configs/vendor/xiaomi/miatoll_defconfig
for c in CONFIG_KSU=y CONFIG_KSU_SUSFS=y CONFIG_KSU_SUSFS_SUS_PATH=y \
         CONFIG_KSU_SUSFS_SUS_MOUNT=y CONFIG_KSU_SUSFS_SUS_KSTAT=y \
         CONFIG_KSU_SUSFS_OPEN_REDIRECT=y CONFIG_KSU_SUSFS_SUS_MAP=y \
         CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y CONFIG_NOMOUNT=y \
         CONFIG_KEYS=y CONFIG_KALLSYMS_ALL=y CONFIG_DEBUG_KERNEL=y \
         CONFIG_THREAD_INFO_IN_TASK=y CONFIG_OVERLAY_FS=y; do
  grep -qxF "$c" "$D" && ok "$c" || bad "$c not in $D"
done

section "AnyKernel3 installer"
need AnyKernel3/anykernel.sh 'device.name1=miatoll'
need AnyKernel3/anykernel.sh '. tools/ak3-core.sh;'
need AnyKernel3/anykernel.sh 'flash_boot'
need AnyKernel3/anykernel.sh 'kernel.string=Kinesis'
for t in ak3-core.sh busybox magiskboot; do
  [ -s "AnyKernel3/tools/$t" ] && ok "tools/$t" || bad "tools/$t missing"
done
[ -x AnyKernel3/META-INF/com/google/android/update-binary ] \
  && ok "update-binary is executable" || bad "update-binary not executable"

if [ "$fail" = "0" ]; then
  printf '\n\033[1;32mAll integration checks passed\033[0m\n'
  exit 0
fi
printf '\n\033[1;31mIntegration checks FAILED\033[0m\n'
exit 1
