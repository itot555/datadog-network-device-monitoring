#!/bin/bash

# VyOS 事前確認スクリプト
# SNMP v3設定前に実行する確認コマンド

echo "=== VyOS 事前確認開始 ==="

echo "1. システム情報確認"
echo "ユーザー: $(whoami)"
echo "ホスト名: $(hostname)"
echo "OS情報: $(cat /etc/os-release | grep PRETTY_NAME)"
echo ""

echo "2. VyOS バージョン確認"
show version 2>/dev/null || echo "VyOSコマンドが利用できません"
echo ""

echo "3. 現在のネットワーク設定確認"
ip addr show eth0
echo ""

echo "4. 現在のSNMP設定確認（もしあれば）"
sudo systemctl status snmpd 2>/dev/null || echo "SNMPサービスは未設定です"
echo ""

echo "5. 必要なパッケージ確認"
dpkg -l | grep snmp || echo "SNMPパッケージが見つかりません"
echo ""

echo "=== 事前確認完了 ==="
echo ""
echo "次のステップ:"
echo "1. VyOS設定モードに入る: configure"
echo "2. 現在の設定確認: show configuration"
echo "3. SNMP設定実行: ./vyos-snmp-v3-setup-fixed.sh"
