#!/usr/bin/env zsh
set -e

# 1. 找到系统默认路由所使用的接口（比如 wlan0、wlp2s0、eth0…）
iface=$(ip route show default | awk '/default/ {print $5; exit}')
if [[ -z "$iface" ]]; then
  echo "⚠️ 无法检测到默认路由接口，请确认已连接网络。"
  exit 1
fi

# 2. 从该接口读取 IPv4 地址和前缀长度（如 192.168.31.123/24）
addr_with_prefix=$(ip -4 -o addr show dev "$iface" | awk '{print $4; exit}')
if [[ -z "$addr_with_prefix" ]]; then
  echo "⚠️ 无法获取接口 $iface 的 IPv4 地址。"
  exit 1
fi
ip=${addr_with_prefix%%/*}
prefix=${addr_with_prefix##*/}

# 3. 将前缀长度转换为点分式子网掩码
mask_int=$(( (0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF ))
mask=$(printf "%d.%d.%d.%d" \
  $(( (mask_int >> 24) & 0xFF )) \
  $(( (mask_int >> 16) & 0xFF )) \
  $(( (mask_int >>   8) & 0xFF )) \
  $((   mask_int        & 0xFF )) )

# 4. 默认网关
gateway=$(ip route show default | awk '/default/ {print $3; exit}')

# 5. DNS（从 /etc/resolv.conf 读取所有 nameserver 条目）
dns=$(grep -E '^nameserver ' /etc/resolv.conf | awk '{print $2}' | paste -sd ' ' -)

# 6. 输出结果
echo "🔍 接口       : $iface"
echo "IPv4 地址   : $ip"
echo "子网掩码     : $mask  (/$prefix)"
echo "默认网关     : ${gateway:-未检测到}"
echo "DNS 服务器  : ${dns:-未检测到}"
