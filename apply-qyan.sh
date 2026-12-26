#!/bin/bash
# Apply Qyan Router Edition overlays, F50D1G41LB hardware patches, and packages
# on top of an OpenWrt 25.12.6 tree already prepared by HeRockOne's apply-to-2512.sh.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
OWTREE=${OWTREE:-/home/antigravity/openwrt}
T="$OWTREE/target/linux/qualcommax"

[ -f "$OWTREE/Makefile" ] || { echo "ERROR: OpenWrt tree not found at $OWTREE"; exit 1; }

echo "== [1/5] Installing F50D1G41LB kernel & DTS patches =="
cp -f "$HERE/patches/478-spi-qpic-snand-write-feature-value-before-exec.patch" \
      "$OWTREE/target/linux/generic/pending-6.12/"
cp -f "$HERE/patches/0191-clk-qcom-ipq-cmn-pll-keep-the-CMN-block-bus-clocks-enabled.patch" \
      "$T/patches-6.12/"

DTS="$T/files/arch/arm64/boot/dts/qcom/ipq5018-wta301.dts"
if grep -q 'nand-ecc-strength = <8>;' "$DTS"; then
	sed -i 's/nand-ecc-strength = <8>;/nand-ecc-strength = <4>;/g' "$DTS"
fi
grep -n 'nand-ecc-strength' "$DTS"

echo "== [2/5] Installing WTA301 Qyan board.d (lan1=WAN, lan2..lan5=LAN) =="
mkdir -p "$T/ipq50xx/base-files/etc/board.d"
cp -f "$HERE/base-files/etc/board.d/90_wta301" "$T/ipq50xx/base-files/etc/board.d/90_wta301"
chmod 755 "$T/ipq50xx/base-files/etc/board.d/90_wta301"

echo "== [3/5] Installing baked-in Qyan Wi-Fi auto-enable & system defaults =="
mkdir -p "$T/ipq50xx/base-files/etc/config" "$T/ipq50xx/base-files/etc/uci-defaults"
cp -f "$HERE/files/etc/config/wireless" "$T/ipq50xx/base-files/etc/config/wireless"
cp -f "$HERE/files/etc/uci-defaults/99-wta301-wireless" "$T/ipq50xx/base-files/etc/uci-defaults/99-wta301-wireless"
cp -f "$HERE/files/etc/uci-defaults/99-wta301-system" "$T/ipq50xx/base-files/etc/uci-defaults/99-wta301-system"

echo "== [4/5] Installing Qyan rootfs overlays (Adblock, Speed Limiter, BBR, TTL65, rc.local) =="
mkdir -p "$OWTREE/files"
cp -a "$HERE/files/." "$OWTREE/files/"
chmod 755 \
	"$OWTREE/files/etc/init.d/qyan-speedlimit" \
	"$OWTREE/files/usr/bin/qyan-speedlimit" \
	"$OWTREE/files/etc/hotplug.d/dhcp/99-qyan-speedlimit" \
	"$OWTREE/files/etc/uci-defaults/99-wta301-wireless" \
	"$OWTREE/files/etc/uci-defaults/99-wta301-system" \
	"$OWTREE/files/etc/uci-defaults/99-qyan-wta301-setup"

echo "== [5/5] Enabling Qyan packages in .config and running make defconfig =="
PKGS=(
	luci-compat
	luci-lua-runtime
	adblock
	luci-app-adblock
	luci-i18n-adblock-vi
	coreutils-sort
	curl
	ca-bundle
	ca-certificates
	sqm-scripts
	luci-app-sqm
	luci-i18n-sqm-vi
	luci-app-nlbwmon
	luci-i18n-nlbwmon-vi
	luci-app-watchcat
	luci-i18n-watchcat-vi
	luci-i18n-base-vi
	luci-i18n-firewall-vi
	luci-i18n-package-manager-vi
	kmod-tcp-bbr
	kmod-nft-netdev
	kmod-nft-bridge
	irqbalance
	htop
	nano
	ethtool
	tcpdump-mini
	iperf3
)

sed -i '/^# CONFIG_LUCI_LANG_vi is not set$/d;/^CONFIG_LUCI_LANG_vi=/d' "$OWTREE/.config"
echo "CONFIG_LUCI_LANG_vi=y" >> "$OWTREE/.config"

for p in "${PKGS[@]}"; do
	sed -i "/^# CONFIG_PACKAGE_${p} is not set$/d;/^CONFIG_PACKAGE_${p}=/d" "$OWTREE/.config"
	echo "CONFIG_PACKAGE_${p}=y" >> "$OWTREE/.config"
done

make -C "$OWTREE" defconfig

echo "== Verifying enabled Qyan packages in .config =="
grep -E "^CONFIG_LUCI_LANG_vi=y$" "$OWTREE/.config" || echo "WARN: LUCI_LANG_vi not enabled!"
grep -E "^CONFIG_PACKAGE_luci-theme-argon=y$" "$OWTREE/.config" || echo "WARN: luci-theme-argon not enabled!"
for p in "${PKGS[@]}"; do
	grep -E "^CONFIG_PACKAGE_${p}=y$" "$OWTREE/.config" || echo "WARN: ${p} not enabled!"
done
echo "== QYAN APPLY DONE =="
