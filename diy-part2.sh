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
# 1. 系统层固化 ath12k 软件加密模式（彻底解决设置密码连不上的硬件加密 Bug）
mkdir -p files/etc/modprobe.d
echo "options ath12k crypto_mode=1" > files/etc/modprobe.d/ath12k.conf

# 2. 使用官方 Hooks 钩子修改 mac80211 驱动源码（绝不破坏原有 Makefile 结构）
cat << 'EOF' >> package/kernel/mac80211/Makefile

define Hooks/Prepare/Post/ath12k_sw_crypto
	sed -i 's/unsigned int ath12k_crypto_mode;/unsigned int ath12k_crypto_mode = 1;/g' $(PKG_BUILD_DIR)/drivers/net/wireless/ath/ath12k/core.c
endef
Hooks/Prepare/Post += ath12k_sw_crypto
EOF

# 3. 使用官方 Hooks 钩子移除 wireless-regdb 中 CN 区域的 DFS 限制（免除 60 秒雷达扫描）
cat << 'EOF' >> package/firmware/wireless-regdb/Makefile

define Hooks/Prepare/Post/remove_cn_dfs
	sed -i '/country CN:/,/^$/ { s/DFS,//g; s/, DFS//g; s/NO-OUTDOOR,//g; s/, NO-OUTDOOR//g }' $(PKG_BUILD_DIR)/db.txt
endef
Hooks/Prepare/Post += remove_cn_dfs
EOF
# 4. 让 OpenClash 自动识别系统内置的 mihomo 内核
mkdir -p files/etc/openclash/core
ln -sf /usr/bin/mihomo files/etc/openclash/core/clash_meta

