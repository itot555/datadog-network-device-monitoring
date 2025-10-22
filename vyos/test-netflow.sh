#!/bin/bash

# NetFlow送信テストスクリプト
# VyOSからDatadog AgentへのNetFlow送信をテストする

echo "=== NetFlow送信テスト開始 ==="

DATADOG_AGENT_IP="<DATADOG_AGENT_PRIVATE_IP>"
VYOS_IP="<VYOS_PRIVATE_IP>"
NETFLOW_PORT="2055"
SFLOW_PORT="6343"

echo "設定情報:"
echo "  Datadog Agent IP: $DATADOG_AGENT_IP"
echo "  VyOS IP: $VYOS_IP"
echo "  NetFlow Port: $NETFLOW_PORT"
echo "  sFlow Port: $SFLOW_PORT"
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

# 2. NetFlowポート確認
echo "2. NetFlowポート確認"
echo "NetFlowポート ($NETFLOW_PORT) への接続確認:"
if timeout 5 bash -c "</dev/tcp/$DATADOG_AGENT_IP/$NETFLOW_PORT" 2>/dev/null; then
    echo "✅ NetFlowポート$NETFLOW_PORT: 接続可能"
else
    echo "❌ NetFlowポート$NETFLOW_PORT: 接続不可"
fi

echo "sFlowポート ($SFLOW_PORT) への接続確認:"
if timeout 5 bash -c "</dev/tcp/$DATADOG_AGENT_IP/$SFLOW_PORT" 2>/dev/null; then
    echo "✅ sFlowポート$SFLOW_PORT: 接続可能"
else
    echo "❌ sFlowポート$SFLOW_PORT: 接続不可"
fi
echo ""

# 3. VyOS NetFlow設定確認
echo "3. VyOS NetFlow設定確認"
echo "現在のNetFlow設定:"
show system flow-accounting 2>/dev/null || echo "VyOS NetFlow設定コマンドが利用できません"
echo ""

# 4. トラフィック生成テスト
echo "4. トラフィック生成テスト"
echo "テスト用トラフィックを生成します..."

# HTTP トラフィック生成
echo "HTTP トラフィック生成:"
curl -s -o /dev/null http://httpbin.org/get 2>/dev/null && echo "✅ HTTP リクエスト成功" || echo "❌ HTTP リクエスト失敗"

# HTTPS トラフィック生成
echo "HTTPS トラフィック生成:"
curl -s -o /dev/null https://httpbin.org/get 2>/dev/null && echo "✅ HTTPS リクエスト成功" || echo "❌ HTTPS リクエスト失敗"

# DNS クエリ生成
echo "DNS クエリ生成:"
nslookup google.com > /dev/null 2>&1 && echo "✅ DNS クエリ成功" || echo "❌ DNS クエリ失敗"

# ICMP トラフィック生成
echo "ICMP トラフィック生成:"
ping -c 3 8.8.8.8 > /dev/null 2>&1 && echo "✅ ICMP ping成功" || echo "❌ ICMP ping失敗"

echo ""

# 5. NetFlowサービス状態確認
echo "5. NetFlowサービス状態確認"
echo "NetFlow関連プロセス:"
ps aux | grep -E "(uacctd|pmacctd|nfcapd)" | grep -v grep || echo "NetFlow関連プロセスが見つかりません"
echo ""

# 6. インターフェース統計確認
echo "6. インターフェース統計確認"
echo "eth0インターフェース統計:"
cat /proc/net/dev | grep eth0 || echo "インターフェース統計を取得できません"
echo ""

# 7. NetFlowエクスポート確認
echo "7. NetFlowエクスポート確認"
echo "NetFlowエクスポート状況:"
if command -v netstat >/dev/null 2>&1; then
    netstat -un | grep $NETFLOW_PORT || echo "NetFlowポートでの通信が見つかりません"
else
    ss -un | grep $NETFLOW_PORT || echo "NetFlowポートでの通信が見つかりません"
fi
echo ""

echo "=== NetFlow送信テスト完了 ==="
echo ""
echo "次のステップ:"
echo "1. Datadog Agent側でNetFlowログを確認:"
echo "   sudo tail -f /var/log/datadog/agent.log | grep -i netflow"
echo ""
echo "2. Datadog Agent NetFlow状態確認:"
echo "   sudo datadog-agent status | grep -A 10 'NetFlow'"
echo ""
echo "3. パケットキャプチャでNetFlow確認:"
echo "   sudo tcpdump -i any -n port $NETFLOW_PORT"
echo ""
echo "4. Datadog UIでNetwork Performance Monitoringを確認"
echo ""
echo "5. 継続的なトラフィック生成:"
echo "   while true; do curl -s http://httpbin.org/get > /dev/null; sleep 10; done"
