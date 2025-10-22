#!/bin/bash

# VyOS SNMP v3 設定スクリプト (修正版)
# Datadog Agent NDM用の設定

# 環境変数のチェック
if [ -z "$DATADOG_AGENT_IP" ]; then
  echo "エラー: DATADOG_AGENT_IP 環境変数が設定されていません"
  echo "使用例: export DATADOG_AGENT_IP=10.0.101.105"
  exit 1
fi

if [ -z "$VYOS_PRIVATE_IP" ]; then
  VYOS_PRIVATE_IP=$(ip route get 1 | awk '{print $7}' | head -1)
  echo "VYOS_PRIVATE_IP が未設定のため、自動検出しました: $VYOS_PRIVATE_IP"
fi

echo "=== VyOS SNMP v3 設定開始 ==="
echo "設定情報:"
echo "  VyOS IP: $VYOS_PRIVATE_IP"
echo "  Datadog Agent IP: $DATADOG_AGENT_IP"
echo ""

# VyOSの設定コマンドを実行
/opt/vyatta/sbin/vyatta-cfg-cmd-wrapper << EOF
begin

# 既存のSNMP設定をクリア(エラー回避のため)
delete service snmp

# SNMP v3 EngineID設定 (必須)
set service snmp v3 engineid '000000000000000000000002'

# SNMP v3 ビュー設定 (最初に作成する必要がある)
set service snmp v3 view ddview oid 1

# SNMP v3 グループ設定 (ビューを参照)
set service snmp v3 group ddgroup mode 'ro'
set service snmp v3 group ddgroup seclevel 'auth'
set service snmp v3 group ddgroup view 'ddview'

# SNMP v3 ユーザー設定 (グループを参照)
set service snmp v3 user ddagent group ddgroup
set service snmp v3 user ddagent auth type sha
set service snmp v3 user ddagent auth plaintext-password 'datadog123!'
set service snmp v3 user ddagent privacy type aes
set service snmp v3 user ddagent privacy plaintext-password 'datadog456!'

# システム情報設定
set service snmp location 'AWS Tokyo - VyOS Test Environment'

# SNMP v2c コミュニティも設定（互換性のため）
set service snmp community public authorization 'ro'

# SNMP listen-address設定 (すべてのインターフェースで待ち受け)
set service snmp listen-address $VYOS_PRIVATE_IP port 161

# SNMP trap-target設定 (Datadog Agentに向けて)
set service snmp v3 trap-target $DATADOG_AGENT_IP user ddagent
set service snmp v3 trap-target $DATADOG_AGENT_IP auth type sha
set service snmp v3 trap-target $DATADOG_AGENT_IP auth plaintext-password 'datadog123!'
set service snmp v3 trap-target $DATADOG_AGENT_IP privacy type aes
set service snmp v3 trap-target $DATADOG_AGENT_IP privacy plaintext-password 'datadog456!'
set service snmp v3 trap-target $DATADOG_AGENT_IP port 162

# インターフェース設定 (eth0)
set interfaces ethernet eth0 description 'WAN Interface for SNMP Monitoring'

# SNMP trap設定をインターフェースに適用
set service snmp trap-source $VYOS_PRIVATE_IP

# 設定のコミットと保存
commit
save

end
EOF

echo "=== SNMP v3 設定完了 ==="

# 設定確認
echo "=== 設定確認 ==="
echo "SNMP設定:"
show configuration service snmp 2>/dev/null || echo "設定確認コマンドが利用できません"

echo ""
echo "インターフェース設定:"
show interfaces ethernet eth0 2>/dev/null || ip addr show eth0

# SNMP サービス状態確認
echo ""
echo "=== SNMP サービス状態確認 ==="
sudo systemctl status snmpd 2>/dev/null || echo "SNMPサービス状態を確認できません"

echo ""
echo "=== 設定完了 ==="
echo "Datadog Agent ($DATADOG_AGENT_IP) からの接続が可能になりました"
echo ""
echo "SNMP v3 認証情報:"
echo "  ユーザー名: ddagent"
echo "  認証プロトコル: SHA"
echo "  認証パスワード: datadog123!"
echo "  プライバシープロトコル: AES"
echo "  プライバシーパスワード: datadog456!"
echo ""
echo "テストコマンド (Datadog Agentから実行):"
echo "snmpwalk -v3 -u ddagent -a SHA -A datadog123! -x AES -X datadog456! -l authPriv $VYOS_PRIVATE_IP 1.3.6.1.2.1.1.1.0"
