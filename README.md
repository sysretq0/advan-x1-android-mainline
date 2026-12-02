# Advan X1 (MT6789) — AOSP `android-mainline` Kernel Bringup

**TL;DR:** Clean, staged Android Common Kernel (`android-mainline`, Linux 7.3.0)
bringup for the Advan X1 (MediaTek MT6789 / Helio G99), following
`device/mainline/common/docs/BRINGUP_OVERVIEW.md` from the lowest SoC subsystem
upward using proven patches from `sysretq0/advan-x1-mainline`.

## Current stage

| Field | Value |
|-------|-------|
| Active stage | **Stage 6a — SPI0, Chipone ICNL9922C TDDI Touch, MT6779 Keypad, Regulator Haptics** |
| Roadmap | [`docs/BRINGUP_ROADMAP.md`](docs/BRINGUP_ROADMAP.md) |
| Upstream kernel | AOSP `kernel/common` `android-mainline` @ `1836b19cdc0abf9c00fae4dd1004b81cc0e0212f` (7.3.0) |
| Base config | `arch/arm64/configs/gki_defconfig` + `config/advan-x1-bringup.configfrag` |
| Patch series | 64 ordered patches (`patches/01-clk/` .. `patches/04-dts/`) |
| Bootloader | **Loki v3** (`advan_x1_v5` baseline) flashed on `lk_a` (do not re-flash `lk_a`); boots Android boot v4 (`boot_a` + `vendor_boot_a`) |
| Telemetry & Console | Unified `/usr/local/bin/loki` (`status`, `collect`, `console`, `mmio`, `smc`, `pmsg`): UART0 (`0x11002000`) persistent `LKCN` ring @ `0xD03E0000`, EL3 SMC/FWMP/SPMT, and `FORCE PMSG LOG` (`RKP_NS`) + `ramoops@48090000` |
| Paired device tree | `sysretq0/android_device_advan_x1` (`device/advan/x1_mainline`) |

## Layout

| Path | Content |
|------|---------|
| `patches/01-clk/` | MT6789 clocks (`apmixedsys`, `topckgen`, `infracfg_ao`, `imp_iic_wrap`, `mmsys`, `mfgcfg`) |
| `patches/02-pinctrl/` | MT6789 PARIS pinctrl / GPIO / EINT |
| `patches/03-soc-core/` | TOPRGU watchdog, SCPSYS, pwrap/MT6366, UFS, I2C, MUSB/T-PHY, MMSYS/MUTEX/SMI/IOMMU, DISP PWM, TPS65132 |
| `patches/03b-display/` | `mediatek-drm`, DSC 1.1, Chipone ICNL9922C panel |
| `patches/03c-gpu/` | Mali-G57 MC2 (`panfrost`) |
| `patches/03d-input/` | SPI0 (`spi-mt65xx`), Chipone ICNL9922C TDDI touch, MT6779 keypad |
| `patches/04-dts/` | Board binding + synced Stage 6a `mt6789.dtsi` & `mt6789-advan-x1.dts` |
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
- [x] Stage 2–6a hardware exit criteria verified via Loki v3 (`loki collect` / `loki console` / `loki pmsg`)
