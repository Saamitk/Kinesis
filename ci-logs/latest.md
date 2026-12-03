# CI failure logs

## step outcome
```
check.log bytes: 9324
build.log bytes: 0
```
## error context
```
check.log-185-In file included from ../include/linux/timer.h:6:
check.log-186-In file included from ../include/linux/ktime.h:25:
check.log-187-In file included from ../include/linux/jiffies.h:12:
check.log:188:./include/generated/timeconst.h:1:1: error: expected identifier or '('
check.log-189-    1 | 100
check.log-190-      | ^
check.log-191-1 warning and 1 error generated.
check.log:192:make[2]: *** [.././Kbuild:64: arch/arm64/kernel/asm-offsets.s] Error 1
check.log-193-make[1]: *** [/home/runner/work/Kinesis/Kinesis/Makefile:1321: prepare0] Error 2
check.log-194-make[1]: Leaving directory '/home/runner/work/Kinesis/Kinesis/out'
check.log-195-make: *** [Makefile:153: sub-make] Error 2
```
## check.log
```
Android (15682573, +pgo, +bolt, +lto, +mlgo, based on r596125) clang version 22.0.2 (https://android.googlesource.com/toolchain/llvm-project de03d430485c884861198b25459851f429cbdbad)
Target: x86_64-unknown-linux-gnu
KernelSU git metadata already present
KernelSU HEAD  : 39959d8b
commit count   : 1
KSU_VERSION    : 30701

[1m== tree layout[0m
  [32mok[0m   KernelSU/kernel/Kbuild
  [32mok[0m   KernelSU/kernel/Kconfig
  [32mok[0m   drivers/kernelsu
  [32mok[0m   drivers/Makefile
  [32mok[0m   drivers/Kconfig
  [32mok[0m   fs/susfs.c
  [32mok[0m   fs/nomount/nomount.c
  [32mok[0m   fs/nomount/Kconfig
  [32mok[0m   fs/Makefile
  [32mok[0m   fs/Kconfig
  [32mok[0m   include/linux/susfs.h
  [32mok[0m   include/linux/susfs_def.h
  [32mok[0m   AnyKernel3/anykernel.sh
  [32mok[0m   AnyKernel3/tools/ak3-core.sh
  [32mok[0m   AnyKernel3/META-INF/com/google/android/update-binary
  [32mok[0m   drivers/kernelsu -> KernelSU/kernel
  [32mok[0m   drivers/Makefile: obj-$(CONFIG_KSU) += kernelsu/
  [32mok[0m   drivers/Kconfig: source "drivers/kernelsu/Kconfig"
  [32mok[0m   fs/Makefile: obj-$(CONFIG_NOMOUNT) += nomount/
  [32mok[0m   fs/Kconfig: source "fs/nomount/Kconfig"
  [32mok[0m   fs/Makefile: obj-$(CONFIG_KSU_SUSFS) += susfs.o

[1m== BakaSU kernel driver[0m
  [32mok[0m   SuSFS v2.4.0
  [32mok[0m   SuSFS is the current release (v2.4.0)
  [32mok[0m   KernelSU/kernel/Kbuild: REPO_NAME := BakaSU
  [32mok[0m   KernelSU/kernel/Kbuild: CONFIG_KSU_SUSFS
  [32mok[0m   KernelSU/kernel/tools/inline_hook_check.mk: ksu_handle_sys_reboot

[1m== hooks BakaSU requires (inline / SuSFS mode, non-GKI 4.14)[0m
  [32mok[0m   fs/exec.c: ksu_handle_execveat
  [32mok[0m   fs/open.c: ksu_handle_faccessat
  [32mok[0m   fs/read_write.c: ksu_handle_sys_read
  [32mok[0m   fs/stat.c: ksu_handle_stat
  [32mok[0m   fs/stat.c: ksu_handle_vfs_fstat
  [32mok[0m   kernel/reboot.c: ksu_handle_sys_reboot
  [32mok[0m   drivers/input/input.c: ksu_handle_input_handle_event
  [32mok[0m   kernel/sys.c: ksu_handle_setresuid
  [32mok[0m   fs/namei.c: filename_lookup exported for SUSFS

[1m== hooks BakaSU refuses (stale SuSFS backports)[0m
  [32mok[0m   fs/read_write.c clean of 'ksu_vfs_read_hook'
  [32mok[0m   fs/exec.c clean of 'ksu_vfs_read_hook'
  [32mok[0m   drivers/input/input.c clean of 'ksu_vfs_read_hook'
  [32mok[0m   fs/read_write.c clean of 'ksu_input_hook'
  [32mok[0m   fs/exec.c clean of 'ksu_input_hook'
  [32mok[0m   drivers/input/input.c clean of 'ksu_input_hook'
  [32mok[0m   fs/read_write.c clean of 'ksu_execveat_hook'
  [32mok[0m   fs/exec.c clean of 'ksu_execveat_hook'
  [32mok[0m   drivers/input/input.c clean of 'ksu_execveat_hook'
  [32mok[0m   fs/read_write.c clean of 'ksu_init_rc_hook'
  [32mok[0m   fs/exec.c clean of 'ksu_init_rc_hook'
  [32mok[0m   drivers/input/input.c clean of 'ksu_init_rc_hook'

[1m== Chrome / app-zygote (native zygote) fix[0m
  [32mok[0m   capability: CAP_CHECKPOINT_RESTORE advertised (bounding-set drop)
  [32mok[0m   cgroup v2 freezer: no spurious unfreeze on task wakeup
  [32mok[0m   cgroup v2 freezer: re-arm trap while still freezing
  [32mok[0m   cgroup v2 freezer: cgroup_enter_frozen present
  [32mok[0m   cgroup v2 freezer: frozen state inherited by new cgroups
  [32mok[0m   ptrace_stop freezer accounting
  [32mok[0m   cgroup freezer: dead exit hook removed

[1m== defconfig[0m
  [32mok[0m   CONFIG_KSU=y
  [32mok[0m   CONFIG_KSU_SUSFS=y
  [32mok[0m   CONFIG_KSU_SUSFS_SUS_PATH=y
  [32mok[0m   CONFIG_KSU_SUSFS_SUS_MOUNT=y
  [32mok[0m   CONFIG_KSU_SUSFS_SUS_KSTAT=y
  [32mok[0m   CONFIG_KSU_SUSFS_OPEN_REDIRECT=y
  [32mok[0m   CONFIG_KSU_SUSFS_SUS_MAP=y
  [32mok[0m   CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y
  [32mok[0m   CONFIG_NOMOUNT=y
  [32mok[0m   CONFIG_KEYS=y
  [32mok[0m   CONFIG_KALLSYMS_ALL=y
  [32mok[0m   CONFIG_DEBUG_KERNEL=y
  [32mok[0m   CONFIG_THREAD_INFO_IN_TASK=y
  [32mok[0m   CONFIG_OVERLAY_FS=y

[1m== AnyKernel3 installer[0m
  [32mok[0m   AnyKernel3/anykernel.sh: device.name1=miatoll
  [32mok[0m   AnyKernel3/anykernel.sh: . tools/ak3-core.sh;
  [32mok[0m   AnyKernel3/anykernel.sh: flash_boot
  [32mok[0m   AnyKernel3/anykernel.sh: kernel.string=Kinesis
  [32mok[0m   tools/ak3-core.sh
  [32mok[0m   tools/busybox
  [32mok[0m   tools/magiskboot
  [32mok[0m   update-binary is executable

[1;32mAll integration checks passed[0m
[1;32m==>[0m configuring vendor/xiaomi/miatoll_defconfig
grep: .config: No such file or directory
grep: .config: No such file or directory
grep: .config: No such file or directory
grep: .config: No such file or directory
grep: .config: No such file or directory
grep: .config: No such file or directory
grep: .config: No such file or directory
grep: .config: No such file or directory
[1;32m==>[0m quick check: prepare + generated headers
make[1]: Entering directory '/home/runner/work/Kinesis/Kinesis/out'
  GEN     ./Makefile
scripts/kconfig/conf  --silentoldconfig Kconfig
  CHK     include/config/kernel.release
  UPD     include/config/kernel.release
  GEN     ./Makefile
  CHK     include/generated/uapi/linux/version.h
  UPD     include/generated/uapi/linux/version.h
  WRAP    arch/arm64/include/generated/uapi/asm/errno.h
  WRAP    arch/arm64/include/generated/uapi/asm/ioctl.h
  WRAP    arch/arm64/include/generated/uapi/asm/ioctls.h
  WRAP    arch/arm64/include/generated/uapi/asm/ipcbuf.h
  WRAP    arch/arm64/include/generated/uapi/asm/kvm_para.h
  WRAP    arch/arm64/include/generated/uapi/asm/mman.h
  WRAP    arch/arm64/include/generated/uapi/asm/msgbuf.h
  WRAP    arch/arm64/include/generated/uapi/asm/poll.h
  WRAP    arch/arm64/include/generated/uapi/asm/resource.h
  WRAP    arch/arm64/include/generated/uapi/asm/sembuf.h
  WRAP    arch/arm64/include/generated/uapi/asm/shmbuf.h
  WRAP    arch/arm64/include/generated/uapi/asm/socket.h
  WRAP    arch/arm64/include/generated/uapi/asm/sockios.h
  WRAP    arch/arm64/include/generated/uapi/asm/swab.h
  WRAP    arch/arm64/include/generated/uapi/asm/termbits.h
  WRAP    arch/arm64/include/generated/uapi/asm/termios.h
  WRAP    arch/arm64/include/generated/uapi/asm/types.h
  CHK     include/generated/utsrelease.h
  UPD     include/generated/utsrelease.h
  HOSTCC  scripts/basic/fixdep
  Using .. as source for kernel
  WRAP    arch/arm64/include/generated/asm/bugs.h
  WRAP    arch/arm64/include/generated/asm/clkdev.h
  WRAP    arch/arm64/include/generated/asm/delay.h
  WRAP    arch/arm64/include/generated/asm/div64.h
  WRAP    arch/arm64/include/generated/asm/dma.h
  WRAP    arch/arm64/include/generated/asm/dma-contiguous.h
  WRAP    arch/arm64/include/generated/asm/early_ioremap.h
  WRAP    arch/arm64/include/generated/asm/emergency-restart.h
  WRAP    arch/arm64/include/generated/asm/hw_irq.h
  WRAP    arch/arm64/include/generated/asm/irq_regs.h
  WRAP    arch/arm64/include/generated/asm/kdebug.h
  WRAP    arch/arm64/include/generated/asm/kmap_types.h
  WRAP    arch/arm64/include/generated/asm/local.h
  WRAP    arch/arm64/include/generated/asm/local64.h
  WRAP    arch/arm64/include/generated/asm/mcs_spinlock.h
  WRAP    arch/arm64/include/generated/asm/mm-arch-hooks.h
  WRAP    arch/arm64/include/generated/asm/msi.h
  WRAP    arch/arm64/include/generated/asm/preempt.h
  WRAP    arch/arm64/include/generated/asm/qrwlock.h
  WRAP    arch/arm64/include/generated/asm/rwsem.h
  WRAP    arch/arm64/include/generated/asm/segment.h
  WRAP    arch/arm64/include/generated/asm/serial.h
  WRAP    arch/arm64/include/generated/asm/set_memory.h
  WRAP    arch/arm64/include/generated/asm/sizes.h
  WRAP    arch/arm64/include/generated/asm/switch_to.h
  WRAP    arch/arm64/include/generated/asm/trace_clock.h
  WRAP    arch/arm64/include/generated/asm/unaligned.h
  WRAP    arch/arm64/include/generated/asm/user.h
  WRAP    arch/arm64/include/generated/asm/vga.h
  WRAP    arch/arm64/include/generated/asm/xor.h
  HOSTCC  scripts/basic/bin2c
  CHK     include/generated/timeconst.h
  CC      kernel/bounds.s
warning: unknown warning option '-Werror=designated-init' [-Wunknown-warning-option]
1 warning generated.
  CHK     include/generated/bounds.h
  UPD     include/generated/bounds.h
  UPD     include/generated/timeconst.h
  CC      arch/arm64/kernel/asm-offsets.s
warning: unknown warning option '-Werror=designated-init' [-Wunknown-warning-option]
In file included from ../arch/arm64/kernel/asm-offsets.c:21:
In file included from ../include/linux/sched.h:15:
In file included from ../include/linux/sem.h:9:
In file included from ../include/uapi/linux/sem.h:5:
In file included from ../include/linux/ipc.h:7:
In file included from ../include/linux/rhashtable.h:26:
In file included from ../include/linux/workqueue.h:9:
In file included from ../include/linux/timer.h:6:
In file included from ../include/linux/ktime.h:25:
In file included from ../include/linux/jiffies.h:12:
./include/generated/timeconst.h:1:1: error: expected identifier or '('
    1 | 100
      | ^
1 warning and 1 error generated.
make[2]: *** [.././Kbuild:64: arch/arm64/kernel/asm-offsets.s] Error 1
make[1]: *** [/home/runner/work/Kinesis/Kinesis/Makefile:1321: prepare0] Error 2
make[1]: Leaving directory '/home/runner/work/Kinesis/Kinesis/out'
make: *** [Makefile:153: sub-make] Error 2
```
