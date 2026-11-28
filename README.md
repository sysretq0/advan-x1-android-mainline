# Advan X1 (MT6789 / Helio G99) — AOSP `android-mainline` Kernel

Clean, patch-series-driven Android Common Kernel (`android-mainline`) port for the **Advan X1** (MediaTek MT6789 / Helio G99), derived from [`advan-x1-mainline`](https://github.com/sysretq0/advan-x1-mainline) for AOSP mainline bring-up.

## Baseline

- **Upstream tree:** AOSP [`kernel/common`](https://android.googlesource.com/kernel/common) `android-mainline`
- **Pinned baseline:** `1836b19cdc0abf9c00fae4dd1004b81cc0e0212f` (Linux `7.3.0`)
- **Toolchain:** AOSP Google Clang `r614150` (`LLVM=1`) + Rust (`rustc` + `rust-src` + `bindgen-cli 0.72.1`)
- **Android Core:** Rust for Linux (`CONFIG_RUST=y`), Rust Binder (`CONFIG_ANDROID_BINDER_IPC_RUST=y`), Rust Ashmem (`CONFIG_ASHMEM_RUST=y`), UFS inline crypto + fallback (`CONFIG_SCSI_UFS_CRYPTO=y`, `CONFIG_BLK_INLINE_ENCRYPTION_FALLBACK=y`)
- **Base config:** `arch/arm64/configs/gki_defconfig` + [`config/advan-x1-aosp.configfrag`](config/advan-x1-aosp.configfrag)
- **Patch series:** 134 ordered patches across `patches/01-clk/` through `patches/07-dts/`, plus out-of-tree MT6789 ConnSys (`drivers/connsys/`) Wi-Fi/BT/WMT modules

## Hardware Support Carried Over

All MT6789 / Advan X1 drivers brought up in `advan-x1-mainline` are included:

- **Core SoC:** 14 MT6789 CCF clock controllers (100% silicon gates), 15 SCPSYS `M8` power domains, 188-pin pinctrl/EINT, hardware CPUFreq, 13-zone LVTS + 4-zone PMIC thermal, TOPRGU watchdog, `s2idle` suspend-to-RAM
- **Display & GPU:** `mediatek-drm` DDP + MIPI DSI + hardware DSC 1.1 (`panel-chipone-icnl9922c` 1080×2460 120 Hz + `tps65132` + `pwm-mtk-disp`), `disp_iommu` + SMI `larb0..7`, Arm Mali-G57 MC2 (`panfrost`)
- **Input, Storage & USB:** Chipone ICNL9922C SPI touchscreen, UFS 2.2, MSDC1 microSD, MUSB dual-role OTG + USB2 T-PHY + RT1711H USB-C PD + SC89601A charger + CW2217 fuel gauge, MT6366/MT6358 PMIC
- **Audio & Connectivity:** MT6789 AFE + MT6366 codec + FS1599 speaker amp + `mt6358-accdet`, MT6789 Gen95 CCCI + DPMAIF cellular modem, out-of-tree ConnSys Wi-Fi STA/SoftAP & native Bluetooth `hci_mtk_stp`, ST21NFCD NFC
- **Sensors & Media:** SCP RV55 IIO sensorhub (`mount-matrix`), AW3641E LED flash/torch, hardware JPEG encoder (`mtk_jpeg`), firmware-free stateless H.264 video decoder (`mtk-vdec-mt6789`)

## Repository Layout

```
patches/
  01-clk/           MT6789 clock controllers & bindings
  02-pinctrl/       MT6789 pinctrl / GPIO / EINT
  03-soc-power/     SCPSYS power domains, SMI, IOMMU, regulator coupler, LVTS
  04-peripherals/   UFS, MSDC, USB, PMIC, Audio, CCCI modem, SCP, JPEG, H.264 VDEC
  05-gpu/           Mali-G57 Panfrost & MFGPLL devfreq
  06-display/       MediaTek DRM DDP, DSI, DSC 1.1, Chipone ICNL9922C panel
  07-dts/           mt6789.dtsi & mt6789-advan-x1.dts
dts/                Synced canonical copies of mt6789.dtsi & mt6789-advan-x1.dts
drivers/connsys/    Out-of-tree MT6789 ConnSys Wi-Fi/BT/WMT kmods
config/             advan-x1-aosp.configfrag & vendor-dlkm-modules.txt
scripts/            verify_patches.sh, build.sh, setup-google-clang.sh
.github/workflows/  GitHub Actions CI producing advan-x1-aosp-kernel.tar.xz
```

## Quick Verification

```bash
# 1. Verify all 134 patches apply cleanly onto AOSP android-mainline + DTS sync + DTC compile
./scripts/verify_patches.sh

# 2. Verify Kconfig merge against gki_defconfig (fast, no kernel compile)
./scripts/build.sh config
```

## CI Output

Every push builds and uploads `advan-x1-aosp-kernel.tar.xz` containing:
- `Image`, `Image.gz`
- `mt6789-advan-x1.dtb`
- `vendor_dlkm/*.ko` (stripped in-tree modules + MT6789 ConnSys Wi-Fi/BT/WMT modules)
- `kernel.config`, `kernelrelease.txt`, `ack_sha.txt`, `sha256sums.txt`
