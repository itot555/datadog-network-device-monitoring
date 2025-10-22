#!/bin/bash

# SNMP Trap送信テストスクリプト
# VyOSからDatadog Agentへのtrap送信をテストする

echo "=== SNMP Trap送信テスト開始 ==="

DATADOG_AGENT_IP="<DATADOG_AGENT_PRIVATE_IP>"
VYOS_IP="<VYOS_PRIVATE_IP>"
SNMP_USER="ddagent"
AUTH_PASS="datadog123!"
PRIV_PASS="datadog456!"

echo "設定情報:"
echo "  Datadog Agent IP: $DATADOG_AGENT_IP"
echo "  VyOS IP: $VYOS_IP"
echo "  SNMP User: $SNMP_USER"
echo ""

# 1. ネットワーク接続確認
#echo "1. ネットワーク接続確認"
#if ping -c 3 $DATADOG_AGENT_IP > /dev/null 2>&1; then
#    echo "✅ Datadog Agentへの接続: OK"
#else
#    echo "❌ Datadog Agentへの接続: NG"
#    exit 1
#fi
echo ""

# 2. SNMP trap送信テスト（複数パターン）
echo "2. SNMP Trap送信テスト"

# テスト1: システム起動通知
echo "テスト1: システム起動通知"
snmptrap -v3 -u $SNMP_USER -a SHA -A $AUTH_PASS -x AES -X $PRIV_PASS -l authPriv \
    $DATADOG_AGENT_IP:162 '' 1.3.6.1.6.3.1.1.5.1 \
    1.3.6.1.2.1.1.3.0 t 12345 \
    1.3.6.1.2.1.1.5.0 s "VyOS-Test-System"

if [ $? -eq 0 ]; then
    echo "✅ システム起動通知: 送信成功"
else
    echo "❌ システム起動通知: 送信失敗"
fi
echo ""

# テスト2: インターフェース状態変化
echo "テスト2: インターフェース状態変化"
snmptrap -v3 -u $SNMP_USER -a SHA -A $AUTH_PASS -x AES -X $PRIV_PASS -l authPriv \
    $DATADOG_AGENT_IP:162 '' 1.3.6.1.6.3.1.1.5.4 \
    1.3.6.1.2.1.2.2.1.1.2 i 2 \
    1.3.6.1.2.1.2.2.1.8.2 i 1

if [ $? -eq 0 ]; then
    echo "✅ インターフェース状態変化: 送信成功"
else
    echo "❌ インターフェース状態変化: 送信失敗"
fi
echo ""

# テスト3: カスタムテストtrap
echo "テスト3: カスタムテストtrap"
snmptrap -v3 -u $SNMP_USER -a SHA -A $AUTH_PASS -x AES -X $PRIV_PASS -l authPriv \
    $DATADOG_AGENT_IP:162 '' 1.3.6.1.4.1.1.1.1 \
    1.3.6.1.4.1.1.1.1.1 s "VyOS-Datadog-Test-Trap" \
    1.3.6.1.4.1.1.1.1.2 s "$(date)"

if [ $? -eq 0 ]; then
    echo "✅ カスタムテストtrap: 送信成功"
else
    echo "❌ カスタムテストtrap: 送信失敗"
fi
echo ""

# 3. VyOS設定確認
echo "3. VyOS SNMP設定確認"
echo "現在のSNMP trap-target設定:"
show service snmp v3 trap-target 2>/dev/null || echo "VyOS設定コマンドが利用できません"
echo ""

# 4. ポート確認
echo "4. ポート確認"
echo "Datadog Agent (162番ポート) への接続確認:"
if timeout 5 bash -c "</dev/tcp/$DATADOG_AGENT_IP/162" 2>/dev/null; then
    echo "✅ ポート162: 接続可能"
else
    echo "❌ ポート162: 接続不可（ファイアウォールまたはサービス未起動の可能性）"
fi
echo ""

echo "=== SNMP Trap送信テスト完了 ==="
echo ""
echo "次のステップ:"
echo "1. Datadog Agent側でログを確認してください"
echo "   sudo tail -f /var/log/datadog/agent.log | grep -i trap"
echo ""
echo "2. Datadog Agent状態を確認してください"
echo "   sudo datadog-agent status | grep -A 10 'Network Devices'"
echo ""
echo "3. Datadog UIでNetwork Device Monitoringを確認してください"
