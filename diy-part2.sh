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
# 1. 系统层与驱动源码层双重强制开启 ath12k 软件加密（彻底解决设置 WPA2/WPA3 密码无法连接的 Bug）
mkdir -p files/etc/modprobe.d
echo "options ath12k crypto_mode=1" > files/etc/modprobe.d/ath12k.conf

sed -i '/define Build\/Prepare/,$d' package/kernel/mac80211/Makefile
cat << 'EOF' >> package/kernel/mac80211/Makefile

define Build/Prepare
	$(call Build/Prepare/Default)
	sed -i 's/unsigned int ath12k_crypto_mode;/unsigned int ath12k_crypto_mode = 1;/g' $(PKG_BUILD_DIR)/drivers/net/wireless/ath/ath12k/core.c
endef
EOF

# 2. 创建内核补丁：动态清除 DFS 雷达标志与 self-managed 锁区（秒开 160MHz，免除 60 秒等待）
for kver in 6.6 6.12; do
    mkdir -p target/linux/generic/patches-${kver}
    cat << 'EOF' > target/linux/generic/patches-${kver}/999-unlock-dfs-and-self-managed.patch
--- a/net/wireless/reg.c
+++ b/net/wireless/reg.c
@@ -2345,6 +2345,9 @@ static void handle_channel_custom(struct wiphy *wiphy,
 	if (!chan)
 		return;
 
+	chan->flags &= ~(IEEE80211_CHAN_RADAR | IEEE80211_CHAN_NO_IR | IEEE80211_CHAN_DISABLED);
+	chan->max_power = 30;
+
 	reg_rule = freq_reg_info_regd(MHZ_TO_KHZ(chan->center_freq),
 				      regd, bw);
 	if (IS_ERR(reg_rule)) {
EOF
done

# 3. 解除 wireless-regdb 规则库中 CN 区域的 DFS 限制
sed -i '/define Build\/Prepare/,$d' package/firmware/wireless-regdb/Makefile
cat << 'EOF' >> package/firmware/wireless-regdb/Makefile

define Build/Prepare
	$(call Build/Prepare/Default)
	sed -i '/country CN:/,/^$/ { s/DFS,//g; s/, DFS//g; s/NO-OUTDOOR,//g; s/, NO-OUTDOOR//g }' $(PKG_BUILD_DIR)/db.txt
endef
EOF
	
