# Advan X1 (MT6789) — AOSP `android-mainline` Kernel Bringup

**TL;DR:** Clean, staged Android Common Kernel (`android-mainline`, Linux 7.3.0)
bringup for the Advan X1 (MediaTek MT6789 / Helio G99), following
`device/mainline/common/docs/BRINGUP_OVERVIEW.md` from the lowest SoC subsystem
upward using proven patches from `sysretq0/advan-x1-mainline`.

## Current stage

| Field | Value |
|-------|-------|
| Active stage | **Stage 6d — SCP RV55 IIO sensorhub, AW3641E flash LED** |
| Roadmap | [`docs/BRINGUP_ROADMAP.md`](docs/BRINGUP_ROADMAP.md) |
| Upstream kernel | AOSP `kernel/common` `android-mainline` @ `1836b19cdc0abf9c00fae4dd1004b81cc0e0212f` (7.3.0) |
| Base config | `arch/arm64/configs/gki_defconfig` + `config/advan-x1-bringup.configfrag` |
| Patch series | 93 ordered patches (`patches/01-clk/` .. `patches/04-dts/`): 01-clk 7, 02-pinctrl 3, 03-soc-core 31, 03b-display 11, 03c-gpu 2, 03d-input 6, 03e-power-thermal 17, 03f-audio 10, 03g-sensors 3, 04-dts 3 |
| Bootloader | **Loki** (`advan_x1_v5` baseline) flashed on `lk_a`; boots Android boot v4 (`boot_a` + `vendor_boot_a`) |
| Telemetry & Console | Unified `sudo loki` (`status`, `collect`, `console`, `mmio`, `smc`, `pmsg`): UART0 (`0x11002000`) persistent `LKCN` ring @ `0xD03E0000`, EL3 SMC/FWMP/SPMT, and `FORCE PMSG LOG` (`RKP_NS`) + `ramoops@48090000` |
| Paired device tree | `sysretq0/android_device_advan_x1` (`device/advan/x1_mainline`) |

> **Stage 6d scope (2026-12-04):** commit `91e0202` ported Stages 6d–6f
> together (SCP sensors, AW3641E flash, CONNSYS Wi-Fi/BT, CCCI modem,
> VDEC/JPEG media, ST21NFC). Twelve minutes later, commit `48fff93`
> reverted to Stage 6d scope only (SCP RV55 sensorhub + AW3641E flash LED),
> per the one-stage-at-a-time rule. Stages 6e/6f are therefore **pending,
> not done** — their code was removed and is to be re-ported stage by stage.
> Stages 6b (power & thermal) and 6c (audio) are already in the tree:
> 6b passed on hardware, 6c kernel passed / HAL wiring (see
> [`docs/BRINGUP_ROADMAP.md`](docs/BRINGUP_ROADMAP.md)).

## Layout

| Path | Content |
|------|---------|
| `patches/01-clk/` | MT6789 clocks (`apmixedsys`, `topckgen`, `infracfg_ao`, `imp_iic_wrap`, `mmsys`, `mfgcfg`) |
| `patches/02-pinctrl/` | MT6789 PARIS pinctrl / GPIO / EINT |
| `patches/03-soc-core/` | TOPRGU watchdog, SCPSYS, pwrap/MT6366, UFS, I2C, MUSB/T-PHY, MMSYS/MUTEX/SMI/IOMMU, DISP PWM, TPS65132 |
| `patches/03b-display/` | `mediatek-drm`, DSC 1.1, Chipone ICNL9922C panel |
| `patches/03c-gpu/` | Mali-G57 MC2 (`panfrost`) |
| `patches/03d-input/` | SPI0 (`spi-mt65xx`), Chipone ICNL9922C TDDI touch, MT6779 keypad (6 patches) |
| `patches/03e-power-thermal/` | Stage 6b: LVTS + PMIC thermal, CPUFreq HW, CW2217 fuel gauge, SC89601A charger, MSDC1 microSD, MT6358 PMIC eFuse (17 patches) |
| `patches/03f-audio/` | Stage 6c: MT6789 AFE, MT6366 codec, FS1599 amp, MT6358 ACCDET, PCM2 voice call (10 patches) |
| `patches/03g-sensors/` | Stage 6d: SCP RV55 IIO sensorhub, AW3641E flash LED (3 patches) |
| `patches/04-dts/` | Board binding + synced Stage 6d `mt6789.dtsi` & `mt6789-advan-x1.dts` (3 patches) |
| `dts/` | Canonical synced copies of `mt6789.dtsi` & `mt6789-advan-x1.dts` |
| `config/` | `advan-x1-bringup.configfrag` (`gki_defconfig` delta) & `vendor-dlkm-modules.txt` |
| `scripts/` | `verify_patches.sh`, `build.sh`, `setup-google-clang.sh`, `toolchain-env.sh` |
| `.github/workflows/build.yml` | CI compiling kernel + DTB + modules and publishing `ci-bringup` release |

## CI output

Every push to `main` builds `advan-x1-aosp-kernel.tar.xz` on GitHub Actions,
uploads the `advan-x1-android-mainline-kernel` artifact, and updates the rolling
`ci-bringup` release (consumed by `android_device_advan_x1` CI to pack Stage 2+
`boot.img`, `vendor_boot.img`, `vendor.img`, and `vendor_dlkm.img`).

## Check

- [x] `./scripts/verify_patches.sh` passes (clean apply, 0 DTS drift, 0 `dtc` warnings)
- [x] `./scripts/build.sh config` passes (`gki_defconfig` + `advan-x1-bringup.configfrag`)
- [x] GitHub Actions `Build AOSP android-mainline Kernel` succeeds
- [x] Stage 2–6b hardware exit criteria verified via Loki (`loki collect` / `loki console` / `loki pmsg`); Stage 6c kernel passed, Stage 6d ported / active (hardware verification of 6d not claimed in-tree)
