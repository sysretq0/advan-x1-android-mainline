#!/bin/bash
# Advan X1 (MT6789) AOSP android-mainline staged kernel build pipeline.
# Applies patches/ onto AOSP kernel/common (android-mainline), merges
# gki_defconfig + config/advan-x1-bringup.configfrag, and builds:
#   - Image / Image.gz
#   - mt6789-advan-x1.dtb
#   - Curated =m modules (and optional out-of-tree modules when enabled in later stages)
#
# Usage:
#   ./scripts/build.sh             -> Full build (CI only; do not run locally on-device)
#   ./scripts/build.sh config      -> Patch + Kconfig verification only (fast, local-safe)
#   ./scripts/build.sh check       -> Fast subsystem compile check (drivers/clk/mediatek/)
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
K=${K:-$REPO/../android-common}
WORK=${WORK:-$REPO/../android-common-worktree}
OUT=${OUT:-$REPO/build}
JOBS=${JOBS:-1}
BASE=${BASE:-1836b19cdc0abf9c00fae4dd1004b81cc0e0212f}
MODE=${1:-full}

. "$REPO/scripts/toolchain-env.sh"

mkdir -p "$OUT"

cd "$K"
echo "== Prepare android-mainline worktree at $BASE =="
if [ ! -e "$WORK/.git" ]; then
	git worktree remove --force "$WORK" 2>/dev/null || true
	rm -rf "$WORK"
	git worktree add --detach "$WORK" "$BASE"
else
	cd "$WORK"
	git reset --hard "$BASE"
	git clean -fdx
fi
cd "$WORK"

echo "== Applying staged MT6789 / Advan X1 patch series =="
count=0
for p in "$REPO"/patches/*/*.patch "$REPO"/patches/*.patch; do
	[ -e "$p" ] || continue
	git apply --whitespace=nowarn "$p"
	count=$((count + 1))
done
echo "Applied $count patches cleanly."

echo "== Checking Rust toolchain availability =="
if [ -n "${CLANG_DIR:-}" ] && [ -z "${LIBCLANG_PATH:-}" ]; then
	LIBCLANG_SO=$(find "$CLANG_DIR" -name 'libclang.so*' 2>/dev/null | head -n 1 || true)
	if [ -n "$LIBCLANG_SO" ]; then
		LIBCLANG_PATH="$(dirname "$LIBCLANG_SO")"
		export LIBCLANG_PATH
	fi
fi
RUST_OK=0
if make ARCH=arm64 O="$OUT" LLVM=1 rustavailable >/dev/null 2>&1; then
	RUST_OK=1
	echo "rust: available ($(rustc --version 2>/dev/null), $(bindgen --version 2>/dev/null))"
else
	echo "WARN: rust toolchain unavailable on this host; CONFIG_RUST symbols skipped in local config check" >&2
fi

echo "== Configuring kernel (gki_defconfig + advan-x1-bringup.configfrag) =="
make ARCH=arm64 gki_defconfig O="$OUT" LLVM=1 >/dev/null
EXTRA_FRAGS=()
if [ -n "${EXTRA_CONFIGFRAGS:-}" ]; then
	read -r -a EXTRA_FRAGS <<< "$EXTRA_CONFIGFRAGS"
fi
scripts/kconfig/merge_config.sh -m -O "$OUT" "$OUT/.config" \
	"$REPO"/config/*.configfrag "${EXTRA_FRAGS[@]}" >/dev/null
make -j"$JOBS" ARCH=arm64 O="$OUT" olddefconfig LLVM=1 >/dev/null

# Verify critical config fragment symbols landed
MISSING=0
VERIFY_FRAGS=("$REPO/config/advan-x1-bringup.configfrag" "${EXTRA_FRAGS[@]}")
while read -r line; do
	case "$line" in
		CONFIG_*=y|CONFIG_*=m)
			sym=${line%%=*}
			want=${line#*=}
			if [ "$RUST_OK" = 0 ]; then
				case "$sym" in
					CONFIG_RUST|CONFIG_RUST_*|CONFIG_ASHMEM_RUST|CONFIG_ANDROID_BINDER_IPC_RUST)
						continue ;;
				esac
			fi
			val=$(grep -E "^$sym=" "$OUT/.config" | head -1 | cut -d= -f2 || true)
			final=$(grep -hE "^$sym=" "${VERIFY_FRAGS[@]}" | tail -1 | cut -d= -f2 || true)
			[ -n "$final" ] && want="$final"
			if [ "$want" = "n" ]; then
				[ -z "$val" ] || { echo "FRAG MISS: $sym=n (got $val)"; MISSING=1; }
			else
				[ "$val" = "$want" ] || { echo "FRAG MISS: $sym=$want (got $val)"; MISSING=1; }
			fi
			;;
	esac
done < <(grep -hE '^CONFIG_[A-Z0-9_]+=(y|m)' "${VERIFY_FRAGS[@]}" | grep -v 'CONFIG_ARCH_')
[ "$MISSING" = 0 ] || { echo "FATAL: fragment symbols missing"; exit 1; }
echo "config ok (rust=$RUST_OK)"

if [ "$MODE" = "config" ]; then
	exit 0
fi

if [ "$MODE" = "check" ]; then
	make -j"$JOBS" ARCH=arm64 O="$OUT" LLVM=1 drivers/clk/mediatek/
	exit 0
fi

echo "== Building Image, Image.gz, and modules (-j$JOBS, LLVM=1) =="
make -j"$JOBS" ARCH=arm64 O="$OUT" LLVM=1 Image Image.gz modules

echo "== Building mt6789-advan-x1.dtb =="
PDTB="$OUT/advan_x1.dts.tmp"
clang -E -nostdinc -undef -D__DTS__ -x assembler-with-cpp \
	-I "$WORK/include" -I "$WORK/include/dt-bindings" -I "$WORK/arch/arm64/boot/dts" \
	"$WORK/arch/arm64/boot/dts/mediatek/mt6789-advan-x1.dts" -o "$PDTB"
"$OUT/scripts/dtc/dtc" -I dts -O dtb -o "$OUT/mt6789-advan-x1.dtb" "$PDTB"
rm -f "$PDTB"

echo "== Staging vendor_dlkm modules =="
MOD_OUT="$OUT/vendor_dlkm/lib/modules"
rm -rf "$OUT/vendor_dlkm"
mkdir -p "$MOD_OUT"
make -j"$JOBS" ARCH=arm64 O="$OUT" LLVM=1 INSTALL_MOD_PATH="$OUT/modules_install" modules_install >/dev/null
while read -r rel; do
	case "$rel" in ''|'#'*) continue ;; esac
	if [ -f "$OUT/$rel" ]; then
		cp -f "$OUT/$rel" "$MOD_OUT/"
	fi
done < "$REPO/config/vendor-dlkm-modules.txt"

if [ -f "$REPO/drivers/connsys/Makefile" ] && [ "${BUILD_CONNSYS:-1}" = "1" ]; then
	make -j"$JOBS" ARCH=arm64 -C "$OUT" M="$REPO/drivers/connsys" LLVM=1 modules
	for ko in \
		btif/common/btif_drv.ko \
		connectivity/connadp.ko \
		connectivity/common/wmt_drv.ko \
		connectivity/wlan/adaptor/wmt_chrdev_wifi.ko \
		connectivity/wlan/core/gen4m/wlan_drv_gen4m_6789.ko \
		connectivity/bt/hci_mtk_stp.ko; do
		cp -f "$REPO/drivers/connsys/$ko" "$MOD_OUT/"
	done
fi

cp -f "$OUT/arch/arm64/boot/Image" "$OUT/Image"
cp -f "$OUT/arch/arm64/boot/Image.gz" "$OUT/Image.gz"
sha256sum "$OUT/Image" "$OUT/Image.gz" "$OUT/mt6789-advan-x1.dtb"
echo "== AOSP android-mainline staged kernel build done =="
