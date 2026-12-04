# Amlogic Boot Scripts for Armbian (`android-friendly`)

**Language / Idioma:** [🟢 English](README.en.md) | [Português](README.md)

## Table of Contents
- [Overview](#overview)
- [Setup](#setup)
- [Supported Devices](#supported-devices)
- [Troubleshooting — Running `aml_autoscript` Manually](#troubleshooting--running-aml_autoscript-manually)
- [How It Works Internally](#how-it-works-internally)

---

## Overview

Armbian images for Amlogic TV Boxes normally rely on secondary u-boot blobs to boot the mainline kernel. In practice, these are unnecessary: the factory u-boot that came with your box is already capable of doing this on its own. All it takes are a few modifications to the Armbian boot scripts.

> **Prerequisite:** the vendor u-boot must be running on eMMC. If your box was reflashed with a different bootloader, restore the stock Android image using the [Amlogic USB Burning Tool](https://androidmtk.com/download-amlogic-usb-burning-tool) before continuing.

> **`android-friendly` branch:** this version is designed to **keep Android support**, leaving it able to boot normally from eMMC. To achieve this, **minimal modifications** are made to the U-Boot environment — only what is necessary to let mainline Linux boot (without removing Android variables and **without custom bootlogo support**).
>
> 💡 **Using mainline Linux exclusively on the box?** It is strongly recommended to use the [`main`](https://github.com/pedrohrigolin/amlogic-bootscripts-Armbian/tree/main) branch, built for mainline-only use (clean U-Boot environment, custom bootlogo support, and HDMI/CVBS display options).

> **Support for kernels > 32 MiB:** unlike the original scripts (limited to 32 MiB by the DTB load address at `0x04000000`), these scripts relocate the DTB to `0x0A000000` and update `gxl-fixup.scr`, opening a **48 MiB** kernel window (`Image` + `.bss`, with a **44 MiB** default limit for the `Image` file).

---

## Setup

### Step 1 — Download the Armbian image

Download the latest Armbian for s9xxx-box. We recommend [bookworm minimal](https://dl.armbian.com/aml-s9xx-box/Bookworm_current_minimal).

---

### Step 2 — Prepare the installation media

Flash the image to the USB drive using **[balenaEtcher](https://etcher.balena.io/)** — the simplest option — or via command line:

```bash
sudo dd if=Armbian_*.img of=/dev/sdX bs=4M status=progress conv=fsync
```

> ⚠️ Replace `/dev/sdX` with your USB drive. Use `lsblk` or `fdisk -l` to confirm the correct device. With `dd`, writing to the wrong device will erase its data without any confirmation prompt.

Mount the FAT partition of the USB drive and replace the boot scripts with the modified ones, overwriting the existing files:

- **[aml_autoscript](https://github.com/pedrohrigolin/amlogic-bootscripts-Armbian/blob/android-friendly/aml_autoscript)**
- **[s905_autoscript](https://github.com/pedrohrigolin/amlogic-bootscripts-Armbian/blob/android-friendly/s905_autoscript)**
- **[emmc_autoscript](https://github.com/pedrohrigolin/amlogic-bootscripts-Armbian/blob/android-friendly/emmc_autoscript)**
- **[gxl-fixup.scr](https://github.com/pedrohrigolin/amlogic-bootscripts-Armbian/blob/android-friendly/gxl-fixup.scr)** *(only if your SoC is GXBB/S905 or GXL/S905X/W/L)*

> **Compiling your own images or preparing multiple USB drives?** You can modify the `.img` file directly before flashing, avoiding the need to edit each drive individually. Mount the image with `losetup`:
>
> ```bash
> sudo losetup -fP Armbian_*.img
> lsblk | grep loop          # identify the device and the FAT partition (usually loopXp1)
> sudo mount /dev/loop0p1 /mnt/armbian_boot
> ```
>
> Copy the scripts normally to `/mnt/armbian_boot/` and **continue through the next steps as usual**, editing `armbianEnv.txt` and other parameters with the image still mounted. Only after completing all configurations, unmount and flash:
>
> ```bash
> sudo umount /mnt/armbian_boot
> sudo losetup -d /dev/loop0
> sudo dd if=Armbian_*.img of=/dev/sdX bs=4M status=progress conv=fsync
> ```

---

### Step 3 — Configure `armbianEnv.txt`

The `armbianEnv.txt` file controls essential boot parameters. Before editing, back up the original:

```bash
sudo cp /mnt/your_usb/armbianEnv.txt /mnt/your_usb/armbianEnv.txt.bak
```

Edit with nano or your preferred editor:

```bash
sudo nano /mnt/your_usb/armbianEnv.txt
```

**Reference content:**

```bash
extraargs=earlycon=meson,0xfe07a000 console=ttyS0,921600n8 rootflags=data=writeback rw no_console_suspend consoleblank=0 fsck.fix=yes fsck.repair=yes net.ifnames=0 watchdog.stop_on_reboot=0 pd_ignore_unused clk_ignore_unused rootdelay=5
bootlogo=false
verbosity=7
usbstoragequirks=0x2537:0x1066:u,0x2537:0x1068:u
console=both

# DTB file for this tvbox
# fdtfile=amlogic/meson-gxl-s905x-nexbox-a95x.dtb
fdtfile=amlogic/meson-sm1-x96-air-gbit.dtb

# set this to the UUID of the root partition (value can be found with blkid or in fstab)
#rootdev=UUID=92139c84-3871-41d7-a3f2-e8a943cbfa87
# or use the default partition label:
#rootdev=LABEL=ROOTFS

# Enable ONLY for gxbb (S905) / gxl (S905X/L/W) to create fake u-boot header
#soc_fixup=gxl-
```

> ⚠️ **This file is a starting point, not a universal configuration.**
>
> The content above works for many devices, but may not work for yours. Different TV boxes, SoCs, and Armbian versions may require different parameters — especially the `extraargs` line.
>
> **Before replacing the file**, compare it against the original `armbianEnv.txt` from the Armbian image and merge carefully. Parameters present in the original and absent here may be required for your hardware. When in doubt, start from the original and apply only the changes you understand. If the system fails to boot, restoring the backup (`armbianEnv.txt.bak`) is the first step to diagnose the issue.

---

### Step 4 — Set the correct `fdtfile`

Change the `fdtfile` line to the DTB that matches your box. Available files can be found in `/boot/dtb/amlogic/` inside the Armbian image.

---

### Step 5 — Set `rootdev` *(optional since version 3)*

By default, `rootdev` is commented out and the system uses the `ROOTFS` label automatically. If you need to specify it manually:

| Media | Value |
|-------|-------|
| USB flash drive | `/dev/sda2` |
| SD card | `/dev/mmcblk0p2` |
| By UUID *(recommended)* | `UUID=<your-uuid>` |
| By label | `LABEL=ROOTFS` |

**How to get the root partition UUID:**

With the system running from the USB drive or SD card, run:

```bash
blkid
```

Expected output:

```
/dev/sda2: UUID="92139c84-3871-41d7-a3f2-e8a943cbfa87" TYPE="ext4" PARTUUID="..."
```

Copy the `UUID=` value of the root partition (usually `sda2` or `mmcblk0p2`) and paste it into `armbianEnv.txt`. The UUID can also be found in `/etc/fstab` or in the original `armbianEnv.txt` from the image, if already filled in.

---

### Step 6 — Enable SoC fixup *(GXBB/GXL only)*

If your box uses a GXBB (S905) or GXL (S905X/W/L) SoC, uncomment the line:

```
soc_fixup=gxl-
```

---

### Step 7 — Boot from USB

1. Power off the box.
2. Insert the USB drive.
3. Press and **hold** the reset button.
4. Power on the box and keep holding for approximately **7 seconds**.
5. If everything is correct, Armbian will boot with a mainline kernel — without any secondary u-boot blobs.

> The first time, holding reset is what makes `aml_autoscript` run and write the new variables. After that, the box looks for SD → USB → eMMC on its own; if no bootable Armbian media is found, it runs the original `bootcmd` and boots Android normally. If reset has no effect, see [Troubleshooting](#troubleshooting--running-aml_autoscript-manually).

---

## Supported Devices

**✅ Fully Tested & Working:**
- S905X, S905W, S912, S905X2, S922X, S905X3, S905X4 (HTV H8)

**⚠️ Partial Support:**
- S905: Boots only on first attempt (known limitation)

**❓ Untested:**
- S905W2: Likely compatible but untested (not currently supported by Armbian kernel)

All files and source files are available on [Github](https://github.com/pedrohrigolin/amlogic-bootscripts-Armbian).

---

## Troubleshooting — Running `aml_autoscript` Manually

> ⚠️ **This section is for when holding the reset button does not run `aml_autoscript`.** If the main method worked, you do not need this.
>
> You no longer need to type U-Boot variables by hand: `aml_autoscript` already does all the configuration. The only thing left is running it manually by interrupting U-Boot over the serial console.

### Prerequisites

- **Serial TTL adapter (3.3V UART):** ⚠️ **Use 3.3V only. 5V will damage the device.** Requires soldering TX/RX/GND pads on the board.
- **Serial terminal software:** PuTTY, Minicom, picocom, or the [picocom-launcher](https://github.com/pedrohrigolin/picocom-launcher) wrapper.
- **A USB drive formatted as FAT32** with the `aml_autoscript` file in its root.

### 🔒 Back Up eMMC Before Anything Else

Although this branch (`android-friendly`) preserves the Android U-Boot environment, backing up the eMMC before making changes is still good practice (from an ARM Linux system running from the USB drive):

```bash
# Compressed backup (a 16GB backup becomes 2-4GB)
sudo dd if=/dev/mmcblkX bs=1M status=progress | gzip -c > backup_emmc_full.img.gz

# To restore:
# gunzip -c backup_emmc_full.img.gz | sudo dd of=/dev/mmcblkX bs=1M status=progress
```

### Step 1 — Connect the serial cable

Solder TX, RX, and GND to the device's UART pads and connect to your PC.

### Step 2 — Open the serial console

```bash
ls -la /dev/ttyUSB*

picocom -b 115200 /dev/ttyUSB0
# or:
minicom -D /dev/ttyUSB0 -b 115200
```

> 💡 As a more convenient alternative on Linux, you can also use [picocom-launcher](https://github.com/pedrohrigolin/picocom-launcher), a wrapper for `picocom`.

### Step 3 — Interrupt U-Boot

With the USB drive connected, power on the device and quickly press `Ctrl+C` or `Enter` to interrupt U-Boot before it boots.

### Step 4 — Run `aml_autoscript`

In the U-Boot console, run:

```bash
usb start
fatload usb 0 $loadaddr aml_autoscript
autoscr $loadaddr
```

> ⚠️ **Keep only 1 USB drive connected** during this procedure. The command above reads the first USB device (`0`).

The script rewrites the variables, runs `saveenv`, and ends with `run start_autoscript`, booting Armbian right after. From then on, you will no longer need the serial console or the reset button.

---

## How It Works Internally

For those who want to understand what happens under the hood — the role of each file in the boot chain.

### `aml_autoscript` — The Route Injector

Runs **only once** per installation, at the moment you force recovery mode (by holding the reset button while powering on) or run it manually over the serial console. Since the variables are written with `saveenv`, the result persists across later boots. On this branch (`android-friendly`), it makes only the minimal changes needed to keep Android intact:

1. **Defines the new boot route** (`start_autoscript`): SD card → USB → eMMC, redirecting the flow to the scripts below without wiping the factory environment (`defenv`) or removing Android variables.
2. **Preserves the vendor's original `bootcmd`:** on first run, it saves the existing `bootcmd` into `bootcmd_orig` and sets `bootcmd` to `run start_autoscript; run bootcmd_orig`. Armbian tries to boot first and, if no bootable media is found, Android boots normally. (Guarding `bootcmd_orig` allows safely re-running `aml_autoscript` without duplicating entries.)
3. **Sets `bootdelay 1` and `upgrade_step 2`**, saves everything with `saveenv`, and calls `run start_autoscript` to start booting immediately.

This version does not include custom bootlogo support. To recompile after editing `aml_autoscript.command`:

```bash
mkimage -C none -A arm -T script -d aml_autoscript.command aml_autoscript
```

### `s905_autoscript` — The External Media Loader

Runs every time the board powers on with a USB drive or SD card connected. It reads `armbianEnv.txt`, loads the Kernel (`0x02000000`), DTB (`0x0A000000`), and Initrd (`0x13000000`) into RAM, prepares the `bootargs`, and hands control to the Kernel to start the operating system.

Relocating the DTB to `0x0A000000` (above the `secmon` reserved range, which reaches `0x083fffff` on SC2, and below GXL BL31 at `0x10000000`) opens a contiguous **48 MiB** window (`0x02000000–0x04ffffff`) for the kernel (`Image` + `.bss`). If the `Image` file exceeds `kernel_max_size` (default `0x2C00000` / **44 MiB**, leaving 4 MiB of headroom for `.bss`, overridable in `armbianEnv.txt`), the script prints a prominent warning on the serial console without blocking boot.

### `emmc_autoscript` — The Internal Storage Loader

Functionally identical to the previous script, but triggered when no bootable USB drive or SD card is connected. It points to the physical address of eMMC memory (`devnum 1`) and mounts the root filesystem from the internal partition.

### `gxl-fixup.scr` — The Fake Header Hack *(GXBB/GXL only)*

The factory bootloaders of GXBB (S905) and GXL (S905X/W/L) families only accept kernels in the legacy `uImage` format (using `bootm`). Modern Armbian uses the `Image` format (using `booti`), which those bootloaders simply refuse.

Instead of compiling legacy-format kernels, the script solves this at runtime:

1. Replaces the standard boot routine (`cmd_do_boot`).
2. Uses `mw.l` to write directly into memory a **fake** legacy u-boot header at address `0x1ffffc0`, just before the Kernel.
3. Injects a valid CRC into the fake header (`cmd_hdr_crc`).
4. Fires `bootm` — the bootloader sees the fake header, believes it's dealing with a valid `uImage`, and boots the modern Linux kernel normally.

> **Restriction:** the Kernel window (`Image` file + `.bss`) is **48 MiB** (`0x02000000–0x04ffffff`, before the `secmon` reserved range at `0x05000000`), with a recommended default limit of **44 MiB** for the `Image` file on disk.

This is why Step 6 instructs you to uncomment `soc_fixup=gxl-` for these SoCs: without this hack, the original bootloader would stall at boot.

---

Feito com 🐧 no IFSP Salto · Tecnologia a serviço da educação pública
