#!/bin/bash

# VyOS NetFlow設定スクリプト
# Datadog Agent NetFlow監視用の設定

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

NETFLOW_PORT="${NETFLOW_PORT:-2055}"
SFLOW_PORT="${SFLOW_PORT:-6343}"

echo "=== VyOS NetFlow設定開始 ==="
echo "設定情報:"
echo "  Datadog Agent IP: $DATADOG_AGENT_IP"
echo "  NetFlow Port: $NETFLOW_PORT"
echo "  sFlow Port: $SFLOW_PORT"
echo "  VyOS IP: $VYOS_PRIVATE_IP"
echo ""

# VyOSの設定コマンドを実行
/opt/vyatta/sbin/vyatta-cfg-cmd-wrapper << EOF
begin

# NetFlow設定
set system flow-accounting interface eth0
set system flow-accounting netflow version 9
set system flow-accounting netflow engine-id 1
set system flow-accounting netflow sampling-rate 1000
set system flow-accounting netflow timeout expiry-interval 60
set system flow-accounting netflow timeout max-active-life 3600

# NetFlowサーバー設定 (Datadog Agentに送信)
set system flow-accounting netflow server $DATADOG_AGENT_IP port $NETFLOW_PORT

# sFlowも設定 (オプション)
set system flow-accounting sflow agent-address $VYOS_PRIVATE_IP
set system flow-accounting sflow sampling-rate 1000
set system flow-accounting sflow server $DATADOG_AGENT_IP port $SFLOW_PORT

# インターフェース説明設定
set interfaces ethernet eth0 description 'NetFlow Monitoring Interface'

# 設定のコミットと保存
commit
save

end
EOF

echo "=== NetFlow設定完了 ==="

# 設定確認
echo "=== 設定確認 ==="
echo "NetFlow設定:"
show system flow-accounting 2>/dev/null || echo "NetFlow設定確認コマンドが利用できません"

echo ""
echo "インターフェース設定:"
show interfaces ethernet eth0 2>/dev/null || ip addr show eth0

# NetFlowサービス状態確認
echo ""
echo "=== NetFlowサービス状態確認 ==="
sudo systemctl status uacctd 2>/dev/null || echo "NetFlowサービス状態を確認できません"

echo ""
echo "=== 設定完了 ==="
echo "NetFlow情報がDatadog Agent ($DATADOG_AGENT_IP:$NETFLOW_PORT) に送信されます"
echo ""
echo "NetFlow設定詳細:"
echo "  バージョン: NetFlow v9"
echo "  サンプリングレート: 1/1000"
echo "  エクスポート間隔: 60秒"
echo "  対象インターフェース: eth0"
echo ""
echo "sFlow設定詳細:"
echo "  サンプリングレート: 1/1000"
echo "  エージェントアドレス: $VYOS_PRIVATE_IP"
echo "  コレクターポート: $SFLOW_PORT"
echo ""
echo "次のステップ:"
echo "1. Datadog AgentでNetFlow設定を有効化"
echo "2. ネットワークトラフィックを生成してテスト"
echo "3. Datadog UIでNetFlowデータを確認"
