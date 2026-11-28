# Advan X1 (MT6789) — AOSP `android-mainline` Kernel Bringup

**TL;DR:** Clean, staged Android Common Kernel (`android-mainline`, Linux 7.3.0)
bringup for the Advan X1 (MediaTek MT6789 / Helio G99), following
`device/mainline/common/docs/BRINGUP_OVERVIEW.md` from the lowest SoC subsystem
upward using proven patches from `sysretq0/advan-x1-mainline`.

## Current stage

| Field | Value |
|-------|-------|
| Active stage | **Stage 2 — Kernel boots (lowest subsystem + serial console)** |
| Roadmap | [`docs/BRINGUP_ROADMAP.md`](docs/BRINGUP_ROADMAP.md) |
| Upstream kernel | AOSP `kernel/common` `android-mainline` @ `1836b19cdc0abf9c00fae4dd1004b81cc0e0212f` (7.3.0) |
| Base config | `arch/arm64/configs/gki_defconfig` + `config/advan-x1-bringup.configfrag` |
| Patch series | 9 ordered patches (`patches/01-clk/` .. `patches/04-dts/`) |
| Bootloader | Loki v5 already flashed on `lk_a` (do not re-flash `lk_a`); boots Android boot v4 (`boot_a` + `vendor_boot_a`) |
| Console | UART0 (`0x11002000`) captured by Loki-Hyp persistent `LKCN` ring + `ramoops@48090000` |
| Paired device tree | `sysretq0/android_device_advan_x1` (`device/advan/x1_mainline`) |

## Layout

| Path | Content |
|------|---------|
| `patches/01-clk/` | MT6789 core clocks (`apmixedsys`, `topckgen`, `infracfg_ao`) |
| `patches/02-pinctrl/` | MT6789 PARIS pinctrl / GPIO / EINT |
| `patches/03-soc-core/` | MT6789 TOPRGU watchdog + reboot-mode binding |
| `patches/04-dts/` | Board binding + Stage 2 minimal `mt6789.dtsi` & `mt6789-advan-x1.dts` |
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

- [ ] `./scripts/verify_patches.sh` passes (clean apply, 0 DTS drift, 0 `dtc` warnings)
- [ ] `./scripts/build.sh config` passes (`gki_defconfig` + `advan-x1-bringup.configfrag`)
- [ ] GitHub Actions `Build AOSP android-mainline Kernel` succeeds
- [ ] Stage 2 exit criterion: kernel banner + UART0 dmesg captured in Loki-Hyp `LKCN`
