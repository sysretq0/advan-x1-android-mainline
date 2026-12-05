# Bringup Roadmap (Advan X1 / MT6789)

**TL;DR:** Follow `device/mainline/common/docs/BRINGUP_OVERVIEW.md` one stage at
a time from lowest SoC subsystem upward, taking proven components verbatim from
`sysretq0/advan-x1-mainline`.

## Stage matrix

| Stage | Scope | Proven `advan-x1-mainline` components | Exit criteria | Status |
|-------|-------|---------------------------------------|---------------|--------|
| 1 | Skeleton | `android_device_advan_x1` (`x1_mainline`, `TARGET_INITIAL_BRINGUP := true`) | `lint_tree.py` + CI passes | Ready |
| 2 | Kernel boots | `01-clk/0001..0002`, `02-pinctrl/0001..0002`, `04-peripherals/0053`, `04-peripherals/0006`, `07-dts/0001`, Stage 2 minimal DTS (`cpus`, `gic`, `timer`, `clk`, `pio`, `watchdog`, `uart0`, 31 EMI-MPU carveouts + `ramoops`) | Kernel log visible in Loki-Hyp `LKCN` UART0 (`0x11002000`) / `ramoops` | **Passed** |
| 3 | init runs | SCPSYS (`03-soc-power/0001..0002`), PMIC wrap + MT6366 (`03-soc-power/0003..0005`, `04-peripherals/0012,0070`), UFS 2.2 (`04-peripherals/0022`) + inline crypto fallback | UFS LUNs (`sda`/`sdb`/`sdc`) + GPT (`super`, `twinmeta`, `twindata`) probed cleanly; first-stage `init` mounts partitions | **Passed (hw)** |
| 4 | Shell + adb | IMP-I2C (`01-clk/0003`, `04-peripherals/0003..0004,0038`), RT1711H TCPC, USB2 T-PHY + MUSB dual-role (`04-peripherals/0024,0057..0058`), ConfigFS FFS (`11200000.usb`) | Root console + `adb shell` via `TARGET_ENABLE_EARLY_ADBD` | **Passed (hw)** |
| 5a | Display (bringup) | MMSYS/MUTEX/SMI/IOMMU (`01-clk/0004`, `03-soc-power/0006..0019`), MIPI-TX + `mediatek-drm` + DSC 1.1 + `panel-chipone-icnl9922c` + `pwm-mtk-disp` + `tps65132` (`04-peripherals/0010..0011,0023`, `06-display/*`) | Boot animation via `swiftshader` + `drmfb-composer` | **Passed (hw)** |
| 5b | Display (GPU) | `mfgcfg` + Mali-G57 MC2 `panfrost` (`01-clk/0005`, `05-gpu/*`) | Boot animation + UI via `mesa` + `gralloc_gbm_mesa` + `drm_hwcomposer` | **Passed (hw)** |
| 6a | Touch & haptics | SPI (`04-peripherals/0001..0002`), `chipone_icnl9922c` (`04-peripherals/0018..0019,0047,0050`), `regulator-haptic` | Touch + vibration work; AOSP/LineageOS 24 recovery verified on slot `_a` | **Passed (hw)** |
| 6b | Power & thermal | CPUFreq HW, LVTS + PMIC thermal, CW2217 fuel gauge, SC89601A charger, MSDC1 microSD | `health` `default-aidl` + thermal zones work | **Passed (hw)** |
| 6c | Audio | MT6789 AFE + MT6366 + FS1599 + ACCDET (`01-clk/0006..0007`, `04-peripherals/0020..0021,0046,0052,0059,0061,0065`) + `fs1599.fsm` | `audio-hal_mainline` playback & capture | **Kernel passed / HAL wiring** |
| 6d | Sensors & LED | SCP RV55 IIO sensorhub (`03g-sensors/*`) + AW3641E flash | `sensors-hal_mainline` reports 5 IIO sensors | **Active (ported)** — ported in `91e0202` (2026-12-04) as part of 6d–6f; `48fff93` reverted to 6d-only 12 min later, so 6d is the active stage |
| 6e | Wi-Fi & BT | CONN PD + BTIF (`03-soc-power/0021`, `04-peripherals/0067`) + `drivers/connsys/` + ConnSys firmware | Wi-Fi (`apex-aosp`) + BT (`default-aidl`) | Pending — ported in `91e0202`, removed by `48fff93`; to be re-ported in Stage 6e |
| 6f | Media / Modem / NFC | MM clocks + JPEG + H.264 VDEC (`01-clk/0008..0009`, `03-soc-power/0022`, `04-peripherals/0072..0075`), CCCI modem (`03-soc-power/0020`, `04-peripherals/0025..0040,0048,0051,0055,0062..0064,0076`), ST21NFCD | Optional subsystems enabled & verified | Pending — ported in `91e0202`, removed by `48fff93`; to be re-ported in Stage 6f |
| 7 | SELinux enforcing | `TARGET_ENABLE_SELOGGER := true`, `check_sepolicy.py` | Enforcing boot, 0 denials in normal session | Pending — device tree started Stage 7 on 2026-12-04 (`TARGET_INITIAL_BRINGUP` removed, Mesa + `drm_hwcomposer`); enforcing still to be verified on-device |
| 8 | Done | Remove `TARGET_INITIAL_BRINGUP`, set `TARGET_SUPPORTS_SUSPEND := true` | Clean release README & verified images | Pending — `TARGET_INITIAL_BRINGUP` removal already done in the device tree (2026-12-04); release README / verified images still pending |

## Rules

- Add **one** stage at a time; never jump ahead before the prior stage exit
  criterion is verified on hardware.
- 2026-12-04 example of that rule: `91e0202` ported Stages 6d–6f together;
  `48fff93` reverted to Stage 6d scope only 12 minutes later. Do not re-add
  6e/6f code (CONNSYS, CCCI modem, VDEC/JPEG, ST21NFC) ahead of its stage.
- Keep `dts/mt6789.dtsi` and `dts/mt6789-advan-x1.dts` strictly scoped to the
  active stage and byte-identical to `patches/04-dts/`.
- Inspect/configure telemetry with unified `sudo loki`.
