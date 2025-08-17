#!/bin/bash

logger "[reset_usb4] Anker TB5 dock detected. Restarting bolt + thunderbolt kernel module..."

# 尝试自动修复 USB4 / Thunderbolt 状态
boltctl power cycle all

# 重载内核模块（可能 USB4 控制器仍用 thunderbolt 模块）
modprobe -r thunderbolt
sleep 1
modprobe thunderbolt

logger "[reset_usb4] Done resetting."

