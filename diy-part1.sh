#!/bin/bash
# diy-part1.sh: OpenWrt DIY script part 1 (Before Update feeds)

# 仅添加 Lucky 源码（HomeProxy官方源自带，切勿在此重复添加）
git clone https://github.com/gdy666/luci-app-lucky.git package/luci-app-lucky
# Lucky：动态取最新版（GitHub release 停在 3.5.0，新版只在作者镜像站）
# 从镜像根目录抓版本号，sort -V 取最大；主站失败则试备用站；都失败保持 Makefile 原值
# 注意：只认正式版目录 vX.Y.Z/（结尾带斜杠），避免把 v3.10.0beta 这类测试版目录误抓成正式版
# （2026-12-08 起四次构建失败就是这么来的：抓出不存在的 3.10.0 正式版，下载 403）
LUCKY_VER=$(curl -fsSL --max-time 20 "https://lucky666.cn/release/" 2>/dev/null | grep -oE "v[0-9]+\.[0-9]+\.[0-9]+/" | sort -u | sort -V | tail -1 | sed 's/^v//; s|/$||')
if [ -z "$LUCKY_VER" ]; then
  LUCKY_VER=$(curl -fsSL --max-time 20 "https://release.66666.host/" 2>/dev/null | grep -oE "v[0-9]+\.[0-9]+\.[0-9]+/" | sort -u | sort -V | tail -1 | sed 's/^v//; s|/$||')
fi
if [ -n "$LUCKY_VER" ]; then
  # 改 Makefile 前先验证安装包在主站/备用站至少一处真能下到，下不到就保持原值，
  # 绝不让 Lucky 的下载问题拖死整个构建
  LUCKY_FILE="lucky_${LUCKY_VER}_Linux_arm64.tar.gz"
  if curl -fsIL --max-time 15 "https://lucky666.cn/release/v${LUCKY_VER}/${LUCKY_VER}_lucky/${LUCKY_FILE}" >/dev/null 2>&1 \
     || curl -fsIL --max-time 15 "https://release.66666.host/v${LUCKY_VER}/${LUCKY_VER}_lucky/${LUCKY_FILE}" >/dev/null 2>&1; then
    # 只改 lucky 核心包的 Makefile，绝不动 luci-app-lucky 界面包（其 PKG_VERSION 3.0.0 是界面版本）
    # 下载源挂主站+备用站两个，哪个通下哪个
    sed -i "s/^PKG_VERSION:=.*/PKG_VERSION:=$LUCKY_VER/" package/luci-app-lucky/lucky/Makefile
    sed -i 's|^PKG_SOURCE_URL:=.*|PKG_SOURCE_URL:=https://lucky666.cn/release/v$(PKG_VERSION)/$(PKG_VERSION)_lucky https://release.66666.host/v$(PKG_VERSION)/$(PKG_VERSION)_lucky|' package/luci-app-lucky/lucky/Makefile
    echo "Lucky 已锁定最新版：$LUCKY_VER"
  else
    echo "Lucky $LUCKY_VER 安装包主站/备用站都下不到，保持 Makefile 原值"
  fi
else
  echo "Lucky 取最新版失败，保持 Makefile 原值"
fi
# 添加 Tailscale Community 源码仓库
echo 'src-git tailscale_community https://github.com/Tokisaki-Galaxy/luci-app-tailscale-community' >> feeds.conf.default
# 添加 Vantage 主题 + 仪表盘源码仓库（官方推荐 src-git feed 方式）
echo 'src-git vantage https://github.com/anothaDev/luci-theme-vantage.git' >> feeds.conf.default
# 给权限
chmod -R 755 ./package/luci-app-lucky/*

echo "diy-part1.sh 执行完成：已添加 Lucky、Tailscale、Vantage。"
