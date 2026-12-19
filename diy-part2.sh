#!/bin/bash
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

# Modify default IP
#sed -i 's/192.168.1.1/192.168.50.5/g' package/base-files/files/bin/config_generate

# Modify default theme
#sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile

# Modify hostname
#sed -i 's/OpenWrt/P3TERX-Router/g' package/base-files/files/bin/config_generate
# 1. 修改 wireless-regdb 源码规则，移除 CN 区域的 DFS 雷达限制并允许 160MHz 组合
cat << 'EOF' >> package/firmware/wireless-regdb/Makefile

define Build/Prepare
	$(call Build/Prepare/Default)
	sed -i '/country CN:/,/^$/ { s/DFS,//g; s/, DFS//g; s/NO-OUTDOOR,//g; s/, NO-OUTDOOR//g }' $(PKG_BUILD_DIR)/db.txt
endef
EOF

# 2. 开机自动加载 CN 管制域
mkdir -p files/etc/modprobe.d
echo "options cfg80211 ieee80211_regdom=CN" > files/etc/modprobe.d/cfg80211.conf

# 3. 解除 self-managed 网卡对外部 wireless-regdb 的屏蔽，允许解锁 160MHz
find build_dir/ target/linux/ -name "reg.c" 2>/dev/null | xargs -r sed -i 's/REGULATORY_WIPHY_SELF_MANAGED/0/g'
find target/linux/ -path "*/patches-*/*.patch" 2>/dev/null | xargs -r grep -l "WIPHY_SELF_MANAGED" | xargs -r sed -i 's/WIPHY_SELF_MANAGED/0/g'
