#!/usr/bin/env zsh
set -e

# —— 1. 检测默认路由接口 —— #
iface=$(ip route show default | awk '/default/ {print $5; exit}')
if [[ -z "$iface" ]]; then
  echo "⚠️ 无法检测到默认路由接口，请确认网络已连通。"
  exit 1
fi
echo "检测到默认路由接口：$iface"

# —— 2. 获取对应的 NM 连接名称 —— #
conn=$(nmcli -t device show "$iface" | awk -F: '/GENERAL.CONNECTION/ {print $2; exit}')
if [[ -z "$conn" || "$conn" == "--" ]]; then
  echo "⚠️ 无法从 NetworkManager 获取接口 $iface 的连接名称，退出。"
  exit 1
fi
echo "对应的 NM 连接名称：$conn"

# —— 3. 启用 DHCP、清除手动 DNS 和手动网关 —— #
sudo nmcli connection modify "$conn" \
  ipv4.method auto \
  ipv4.gateway "" \
  ipv4.dns "" \
  ipv4.ignore-auto-dns no

# —— 4. 重启连接使配置生效 —— #
echo "正在重启连接 $conn …"
sudo nmcli connection down "$conn"
sudo nmcli connection up   "$conn"

# —— 5. 验证并输出结果 —— #
#   IP / DNS 由 NetworkManager 输出
ip_addr=$(nmcli -g ipv4.addresses connection show "$conn" | head -n1)
dns_srv=$(nmcli -g ipv4.dns       connection show "$conn" | paste -sd ' ')
gateway=$(nmcli -g ipv4.gateway   connection show "$conn")

echo "✅ '$conn' 已切换到 DHCP 模式："
echo "   IPv4 地址 : ${ip_addr:-未获取到}"
echo "   默认网关 : ${gateway:-已自动获取失败}"
echo "   DNS       : ${dns_srv:-已自动获取失败}"
