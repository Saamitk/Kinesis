# Kinesis

Kernel for the Xiaomi sm6250 family — **miatoll**: Redmi Note 9S, Redmi Note 9 Pro,
Redmi Note 9 Pro Max, Redmi Note 9 Pro (India), POCO M2 Pro
(`curtana`, `curtana_in`, `excalibur`, `joyeuse`, `gram`).

* Linux **4.14.357-openela**
* **BakaSU** (`Baka-SU/BakaSU`) — KernelSU kernel driver, non-GKI / legacy mode
* **SuSFS v2.4.0** — with the current *inline hook* integration
* **NoMount** — VFS-level systemless injection, **no mounts**
* AnyKernel3 flashable zip, built by GitHub Actions

---

## What is in the root stack

| Component | Version | Integration |
| --- | --- | --- |
| BakaSU kernel driver | `Baka-SU/BakaSU` @ main | `KernelSU/kernel`, linked through `drivers/kernelsu` |
| SuSFS | v2.4.0 | `fs/susfs.c` + inline hooks (`CONFIG_KSU_SUSFS*`) |
| NoMount | `maxsteeel/nomount` @ master | `fs/nomount/` (`CONFIG_NOMOUNT`) |
| Hook mode | **SuSFS inline hook** | the tracepoint hook is GKI2-only, manual hook is not needed |

BakaSU is *not* a drop-in KernelSU copy: at build time it greps the tree
(`KernelSU/kernel/tools/inline_hook_check.mk`) and hard-fails if any of the
hooks it needs is missing, or if an obsolete hook from an old SuSFS backport
is still present. All of them are wired in this tree:

```
fs/exec.c                 ksu_handle_execveat
fs/open.c                 ksu_handle_faccessat
fs/read_write.c           ksu_handle_sys_read
fs/stat.c                 ksu_handle_stat, ksu_handle_vfs_fstat
fs/namei.c                filename_lookup() exported
kernel/reboot.c           ksu_handle_sys_reboot
kernel/sys.c              ksu_handle_setresuid  (__sys_setresuid is not split out on 4.14)
drivers/input/input.c     ksu_handle_input_handle_event
```

SuSFS' `CONFIG_THREAD_INFO_IN_TASK` dependency is satisfied through
`arch/arm64/Kconfig`; `CONFIG_KALLSYMS_ALL=y` (needs `CONFIG_DEBUG_KERNEL`) is
required because the non-GKI driver resolves every symbol at runtime.

`options root` installs a **metamodule-capable root**; NoMount itself installs
as a metamodule and injects files at the VFS layer, so `mount` output stays
clean — that is the whole point of the NoMount path.

## Chrome / app-zygote fix

Symptom: Chrome updates itself, you open it, and from then on **no app opens**
(icons spin, Settings sits on its splash screen, the device gets slower and
slower). A reboot helps for a while.

What happens: every Chromium renderer is spawned through Android's *native app
zygote* (`com.android.chrome_zygote_native` + `:sandboxed_process0:*`). That
child does three things a 4.14 kernel had to be patched for:

1. it is placed in a **cgroup v2** and **frozen/unfrozen** with the task
   freezer while it specializes,
2. it drops its **capability bounding set** by iterating capabilities, and
3. it needs `CAP_CHECKPOINT_RESTORE` to exist.

On a stock 4.14 tree the freezer can flip a cgroup to the unfrozen state
while a task is still waking up inside it (`cgroup_leave_frozen(true)` on the
signal path), the "frozen" bookkeeping is wrong on exit, and capability 40
does not exist at all — `PR_CAPBSET_READ` returns `EINVAL`, the zygote child
aborts, `system_server` retries in a tight loop and every subsequent app start
queues behind it. Chrome updating itself is what forces new renderers to be
spawned, which is why the breakage shows up right after a Chrome update.

This tree carries the fixes:

| Fix | Where |
| --- | --- |
| cgroup v2 freezer: no spurious unfreeze | `kernel/signal.c`, `kernel/cgroup/freezer.c` |
| cgroup v2 freezer: correct exit accounting | `kernel/cgroup/cgroup.c` |
| cgroup v2 freezer: frozen state inherited | `kernel/cgroup/cgroup.c` |
| `CAP_CHECKPOINT_RESTORE` (40) advertised | `include/uapi/linux/capability.h` |
| SELinux classmap for the new capability | `security/selinux/include/classmap.h` |

`tools/check-integration.sh` verifies all of the above before a build starts,
and `build.sh` refuses to package a zip if they ever disappear.

## Building

### GitHub Actions

Push to any branch, or run **Kernel Build** manually. The workflow

1. installs `bc bison flex libssl-dev libelf-dev` and AOSP clang,
2. runs `tools/check-integration.sh` (static integration check),
3. runs `./build.sh --quick all` (compiles the root stack, the freezer fix and
   the driver in about a minute),
4. builds `Image.gz` and packs an AnyKernel3 zip,
5. uploads `Kinesis-miatoll-BakaSU-<version>-<date>.zip` + `.sha256sum`.

A release is published for `Kinesis*` tags, for a manual run with *release*
ticked, or for a commit whose message contains `[release]`.

### Locally

```bash
./build.sh                 # full build + AnyKernel3 zip
./build.sh -c              # clean first
./build.sh --quick all     # only the integration objects (fast)
./build.sh --no-zip        # kernel image only
./build.sh --llvm r596125  # pick another AOSP clang
```

The toolchain is AOSP clang 22 (`r596125`), `LLVM_IAS=1`, `ld.lld`; no GNU
binutils are used for the target. It is downloaded into `toolchains/`
automatically.

### Flashing

Flash the zip with a custom recovery (TWRP, OrangeFox) or any AnyKernel3-aware
flasher. The installer only replaces the kernel inside `boot` and keeps the
existing ramdisk.

After the first boot install the **BakaSU manager** (`v4.2.0-rc3` or newer,
`ReSukiSU_*.apk` from the BakaSU releases) and the **NoMount metamodule**.
A metamodule (magic-mount or overlayfs) is required by BakaSU v3+ module
mounting.

## Layout

```
KernelSU/                        BakaSU kernel driver (vendored, see KernelSU/LICENSE)
drivers/kernelsu -> ../KernelSU/kernel
fs/susfs.c                       SuSFS v2.4.0
include/linux/susfs.h|susfs_def.h
fs/nomount/                      NoMount
AnyKernel3/                      flashable installer
tools/check-integration.sh       static integration checks (CI gate)
tools/prepare-kernelsu-git.sh    creates the git metadata BakaSU's Kbuild wants
tools/test-ak3.sh                verifies the packaged installer
build.sh                         build recipe
.github/workflows/kernel-build.yml
```

## Credits

* [clarencelol](https://github.com/clarencelol/kernel_xiaomi_sm6250) / [AzyrRuthless](https://github.com/AzyrRuthless/kernel_xiaomi_sm6250) — tree
* [Baka-SU/BakaSU](https://github.com/Baka-SU/BakaSU) — root solution
* [simonpunk/susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu), [JackA1ltman](https://github.com/JackA1ltman/NonGKI_Kernel_Build_2nd) — SuSFS 4.14 backport
* [maxsteeel/nomount](https://github.com/maxsteeel/nomount) — NoMount
* [osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3)
* [LineageOS](https://github.com/LineageOS/android_kernel_samsung_sm7125) — the cgroup-v2-freezer backports behind the Chrome fix
