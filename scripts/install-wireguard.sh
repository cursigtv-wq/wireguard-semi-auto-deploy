#!/bin/bash


# ======================================
# WireGuard 半自动部署脚本
# Ubuntu / Debian
# ======================================


set -e


echo "================================"
echo " WireGuard 半自动部署开始"
echo "================================"



# 检查root

if [ "$EUID" -ne 0 ]; then

echo "请使用root执行"

exit 1

fi



# 检查系统

if ! command -v apt >/dev/null 2>&1
then

echo "仅支持 Debian / Ubuntu"

exit 1

fi



echo ""

echo "[1] 安装 WireGuard"


apt update

apt install wireguard curl ufw -y



echo ""

echo "[2] 创建 WireGuard目录"



mkdir -p /etc/wireguard

cd /etc/wireguard



echo ""

echo "[3] 检测公网网卡"



NIC=$(ip route show default | awk '{print $5}' | head -1)



echo "当前网卡: $NIC"



echo ""

echo "[4] 开启IP转发"



cat >/etc/sysctl.d/99-wireguard.conf <<EOF

net.ipv4.ip_forward=1

EOF


sysctl --system



echo ""

echo "[5] 生成服务器密钥"



if [ ! -f server_private.key ]; then


wg genkey > server_private.key


cat server_private.key | wg pubkey > server_public.key


else

echo "服务器密钥已经存在"

fi



echo ""

echo "[6] 生成客户端密钥"



if [ ! -f client_private.key ]; then


wg genkey > client_private.key


cat client_private.key | wg pubkey > client_public.key


else

echo "客户端密钥已经存在"

fi



echo ""

echo "================================"

echo "密钥生成完成"

echo "================================"



echo ""

echo "服务器私钥:"

cat server_private.key


echo ""

echo "服务器公钥:"

cat server_public.key



echo ""

echo "客户端私钥:"

cat client_private.key


echo ""

echo "客户端公钥:"

cat client_public.key



echo ""

echo "================================"

echo "请手动创建 /etc/wireguard/wg0.conf"

echo "参考模板如下:"
echo "================================"


cat <<EOF


[Interface]

Address = 10.0.0.1/24

MTU = 1420

ListenPort = 51820

PrivateKey = 填入 server_private.key 内容



PostUp = iptables -A FORWARD -i wg0 -j ACCEPT

PostUp = iptables -A FORWARD -o wg0 -j ACCEPT

PostUp = iptables -t nat -A POSTROUTING -o $NIC -j MASQUERADE



PostDown = iptables -D FORWARD -i wg0 -j ACCEPT

PostDown = iptables -D FORWARD -o wg0 -j ACCEPT

PostDown = iptables -t nat -D POSTROUTING -o $NIC -j MASQUERADE



[Peer]

PublicKey = 填入 client_public.key 内容

AllowedIPs = 10.0.0.2/32



EOF



echo ""

echo "================================"

echo "客户端配置模板"

echo "================================"



cat <<EOF


[Interface]

PrivateKey = 填入 client_private.key

Address = 10.0.0.2/24

DNS = 1.1.1.1

MTU = 1420



[Peer]

PublicKey = 填入 server_public.key

Endpoint = VPS公网IP:51820

AllowedIPs = 0.0.0.0/0

PersistentKeepalive = 25


EOF



echo ""

echo "================================"

echo "下一步手动操作:"
echo "================================"


echo "1. 编辑:"
echo

echo "vim /etc/wireguard/wg0.conf"


echo

echo "2. 填写Key"

echo

echo "3. 设置权限"

echo

echo "chmod 600 /etc/wireguard/*"


echo

echo "4. 启动"

echo

echo "wg-quick up wg0"


echo

echo "5. 开机启动"

echo

echo "systemctl enable wg-quick@wg0"


echo

echo "6. 开放端口"

echo

echo "ufw allow 51820/udp"



echo ""

echo "部署准备完成"
