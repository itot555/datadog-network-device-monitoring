#!/bin/bash

# Datadog Agent側でのSNMP Trap受信確認スクリプト

echo "=== Datadog Agent SNMP Trap受信確認 ==="

# 1. Datadog Agent状態確認
echo "1. Datadog Agent状態確認"
echo "Agent全体の状態:"
sudo datadog-agent status | head -20
echo ""

# 2. Network Device Monitoring状態確認
echo "2. Network Device Monitoring状態確認"
sudo datadog-agent status | grep -A 20 "Network Devices" || echo "Network Device Monitoring情報が見つかりません"
echo ""

# 3. SNMP設定確認
echo "3. SNMP設定確認"
echo "SNMP check状態:"
sudo datadog-agent check snmp || echo "SNMP checkでエラーが発生しました"
echo ""

# 4. ポート162の待ち受け状態確認
echo "4. ポート162の待ち受け状態確認"
echo "ポート162でのリスニング状態:"
sudo netstat -ulnp | grep :162 || echo "ポート162でリスニングしているプロセスが見つかりません"
echo ""

# 5. ファイアウォール設定確認
echo "5. ファイアウォール設定確認"
if command -v ufw >/dev/null 2>&1; then
    echo "UFW状態:"
    sudo ufw status
elif command -v iptables >/dev/null 2>&1; then
    echo "iptables設定 (UDP 162番ポート関連):"
    sudo iptables -L -n | grep 162 || echo "162番ポート関連のルールが見つかりません"
else
    echo "ファイアウォール設定ツールが見つかりません"
fi
echo ""

# 6. Datadog Agentログ確認
echo "6. Datadog Agentログ確認"
echo "最新のSNMP/Trap関連ログ (最新20行):"
sudo tail -20 /var/log/datadog/agent.log | grep -i -E "(snmp|trap|network)" || echo "SNMP/Trap関連ログが見つかりません"
echo ""

# 7. リアルタイムログ監視の開始
echo "7. リアルタイムログ監視"
echo "以下のコマンドでリアルタイムログ監視を開始できます:"
echo "sudo tail -f /var/log/datadog/agent.log | grep -i -E '(snmp|trap|network)'"
echo ""

# 8. 設定ファイル確認
echo "8. 設定ファイル確認"
echo "datadog.yaml内のnetwork_devices設定:"
sudo grep -A 15 "network_devices:" /etc/datadog-agent/datadog.yaml || echo "network_devices設定が見つかりません"
echo ""

echo "SNMP設定ファイル:"
if [ -f "/etc/datadog-agent/conf.d/snmp.d/conf.yaml" ]; then
    echo "✅ SNMP設定ファイルが存在します"
    sudo head -10 /etc/datadog-agent/conf.d/snmp.d/conf.yaml
else
    echo "❌ SNMP設定ファイルが見つかりません"
fi
echo ""

# 9. テスト用trapリスナー
echo "9. テスト用trapリスナー"
echo "手動でtrapを受信テストする場合は以下のコマンドを実行:"
echo "sudo tcpdump -i any -n port 162"
echo ""

echo "=== 確認完了 ==="
echo ""
echo "トラブルシューティング:"
echo "1. ポート162がリスニングされていない場合:"
echo "   - datadog.yamlのnetwork_devices設定を確認"
echo "   - Datadog Agentを再起動: sudo systemctl restart datadog-agent"
echo ""
echo "2. trapが受信されていない場合:"
echo "   - ファイアウォール設定を確認"
echo "   - VyOSからのネットワーク接続を確認"
echo "   - SNMP v3認証情報が一致しているか確認"
