#!/usr/bin/env zsh
set -e

# —— 1. 检测默认路由接口 —— #
iface=$(ip route show default | awk '/default/ {print $5; exit}')
if [[ -z "$iface" ]]; then
  echo "⚠️ 无法检测到默认路由接口，请确认已联网。"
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

# —— 3. 读取当前 DHCP 分配的 IPv4 地址 —— #
addr_pref=$(nmcli -g ipv4.addresses connection show "$conn" | head -n1)
if [[ -z "$addr_pref" ]]; then
  echo "⚠️ 无法读取连接 $conn 的 IPv4 地址，退出。"
  exit 1
fi
ip=${addr_pref%%/*}
prefix=${addr_pref##*/}
echo "当前 DHCP 分配 IP：$ip (/$prefix)"

# —— 4. 切换为手动并设置静态参数 —— #
#    子网掩码 255.255.255.0 对应 /24
sudo nmcli connection modify "$conn" \
  ipv4.method manual \
  ipv4.addresses "$ip/24" \
  ipv4.gateway 192.168.31.114 \
  ipv4.dns 192.168.31.114 \
  ipv4.ignore-auto-dns yes

# —— 5. 重启连接 —— #
echo "正在重启连接 $conn …"
sudo nmcli connection down "$conn"
sudo nmcli connection up   "$conn"

# —— 完成 —— #
echo "✅ '$conn' 已设置为静态 IP："
echo "   IP       : $ip"
echo "   掩码     : 255.255.255.0 (/24)"
echo "   网关     : 192.168.31.114"
echo "   DNS      : 192.168.31.114"
