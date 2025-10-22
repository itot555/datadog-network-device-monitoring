# Datadog Network Device Monitoring

このリポジトリは、Datadog Network Device Monitoringの学習・検証用のサンプル実装です。

> **📌 重要な注意事項**
> - このリポジトリは**教育・学習目的**のサンプルコードです
> - デモ環境用の認証情報が含まれています（本番環境では使用しないでください）
> - AWS環境でのコスト発生に注意してください
> - 使用後はリソースを削除することを推奨します（`terraform destroy`）

## ✨ 主な特徴

- 🔒 **SNMP v3監視**: SHA認証とAES暗号化によるセキュアなデバイス監視
- 📊 **NetFlow v9**: リアルタイムネットワークトラフィックフロー分析
- 🌊 **sFlow**: サンプリングベースの補完的トラフィック監視
- 🚀 **Infrastructure as Code**: Terraformによる自動デプロイ
- 🔐 **セキュリティ重視**: SSH鍵ベース認証、暗号化通信
- 📝 **包括的ドキュメント**: 日本語による詳細なセットアップガイド
- 🧪 **テストスクリプト**: すぐに使える動作確認スクリプト

## 🎯 このリポジトリの対象者

- Datadogのネットワーク監視機能を学びたい方
- SNMP v3やNetFlowの実装方法を学びたい方
- Infrastructure as Codeでネットワーク監視環境を構築したい方
- VyOSルーターの監視設定を学びたい方

## 🚀 クイックスタート

```bash
# リポジトリをクローン
git clone https://github.com/YOUR_USERNAME/datadog-network-device-monitoring.git
cd datadog-network-device-monitoring/vyos

# 設定ファイルをコピー
cp terraform.tfvars.example terraform.tfvars

# terraform.tfvarsを編集（VPC ID、サブネットIDなどを設定）
vi terraform.tfvars

# デプロイ
terraform init
terraform apply
```

## 概要

Datadog Network Device Monitoring は、ネットワークインフラストラクチャの可視性とパフォーマンス監視を提供するソリューションです。このプロジェクトでは、以下の監視機能を実装しています：

- **SNMP v3監視**: セキュアなデバイス状態監視とトラップ受信
- **NetFlow v9**: ネットワークトラフィックフロー分析
- **sFlow**: サンプリングベースのトラフィック監視
- **Network Performance Monitoring**: リアルタイムネットワークパフォーマンス分析

## アーキテクチャ

```
┌─────────────────────┐    SNMP v3 (UDP/161,162)     ┌─────────────────────┐
│   VyOS Router       │ ◄─────────────────────────► │ Datadog Agent       │
│   (EC2 Instance)    │                              │   (EC2 Instance)    │
│   ・Public IP       │    NetFlow v9 (UDP/2055)     │   ・Private IP      │
│   ・Private IP      │ ─────────────────────────► │                     │
│                     │                              │   monitoring ports: │
│   sending:          │    sFlow (UDP/6343)          │   ・161/UDP (SNMP)  │
│   ・SNMP queries    │ ─────────────────────────► │   ・162/UDP (Trap)  │
│   ・NetFlow data    │                              │   ・2055/UDP (Flow) │
│   ・sFlow data      │                              │   ・6343/UDP (sFlow)│
└─────────────────────┘                              └─────────────────────┘
         │                                                     │
         │                                                     │
         │                                                     │
         ▼                                                     ▼
┌──────────────────────────────────────┐          ┌─────────────────────────┐
│         AWS VPC Network              │          │   Datadog Cloud         │
│  ・Security Groups                   │          │   ・Network Devices     │
│  ・Network ACLs                      │          │   ・NPM Dashboard       │
│  ・Route Tables                      │          │   ・Flow Analytics      │
└──────────────────────────────────────┘          └─────────────────────────┘
```

## ディレクトリ構造

```
datadog-network-device-monitoring/
├── README.md                           # このファイル
└── vyos/                              # VyOSルーター監視実装
    ├── README.md                      # VyOS固有の詳細ドキュメント
    ├── compute.tf                     # VyOS EC2インスタンス定義
    ├── main.tf                        # Terraformメイン設定
    ├── variables.tf                   # 変数定義
    ├── outputs.tf                     # 出力値定義
    ├── locals.tf                      # ローカル値定義
    ├── servers.sh                     # VyOS初期化スクリプト
    ├── terraform.tfvars               # Terraform変数値
    │
    ├── vyos-snmp-v3-setup-fixed.sh    # SNMP v3設定スクリプト
    ├── vyos-netflow-setup.sh          # NetFlow設定スクリプト
    ├── vyos-pre-setup-check.sh        # 事前確認スクリプト
    │
    ├── datadog-ndm-config.yaml        # Datadog SNMP設定
    ├── datadog-netflow-config.yaml    # Datadog NetFlow設定
    ├── datadog-agent-config-ndm.yaml  # Agent NDM設定
    ├── datadog-agent-config-netflow.yaml # Agent NetFlow設定
    │
    ├── test-snmp-trap.sh              # SNMP Trapテストスクリプト
    ├── test-netflow.sh                # NetFlowテストスクリプト
    ├── datadog-agent-trap-verification.sh # Agent側確認スクリプト
    │
    └── keys/                          # SSH鍵ファイル（自動生成）
        ├── vyos-ssh-key              # プライベートキー
        └── vyos-ssh-key.pub          # パブリックキー
```

## 監視機能

### 1. **SNMP v3 監視**
- **セキュリティ**: SHA認証 + AES暗号化
- **プロトコル**: UDP/161 (Query), UDP/162 (Trap)
- **監視項目**: 
  - システム情報（アップタイム、名前、説明）
  - インターフェース統計（トラフィック、状態）
  - CPU・メモリ使用率
  - リアルタイムトラップ受信

### 2. **NetFlow v9 監視**
- **プロトコル**: UDP/2055
- **サンプリングレート**: 1/1000
- **収集データ**:
  - フロー統計（送信元/宛先IP、ポート）
  - トラフィック量（バイト数、パケット数）
  - セッション情報（開始/終了時刻、継続時間）
  - QoS情報（ToS/DSCP値）

### 3. **sFlow 監視**
- **プロトコル**: UDP/6343
- **サンプリングレート**: 1/1000
- **用途**: 補完的なトラフィック監視

## 前提条件

このプロジェクトを実行する前に、以下のインフラストラクチャとツールの準備が必要です：

### 1. AWS環境の準備
以下のAWSリソースが事前にセットアップされている必要があります：

- **VPC**: ネットワーク環境（例: 10.0.0.0/16）
- **パブリックサブネット**: VyOSルーターをデプロイするサブネット
- **インターネットゲートウェイ**: VPCに接続済み
- **ルートテーブル**: パブリックサブネット用（0.0.0.0/0 → IGW）
- **セキュリティグループ**: 以下のインバウンドルールを含むもの
  - SSH (22/TCP): 管理アクセス用
  - SNMP (161/UDP, 162/UDP): SNMP監視用
  - NetFlow (2055/UDP): NetFlow収集用
  - sFlow (6343/UDP): sFlow収集用

### 2. Datadog Agent サーバーの準備
VyOSルーターと同じVPC内に、Datadog Agentがインストールされたサーバー（EC2インスタンス等）が必要です：

- **要件**:
  - VPC内のプライベートまたはパブリックサブネットに配置
  - VyOSルーターからのUDP通信を受信可能なセキュリティグループ設定
  - Datadog Agentバージョン 7.x 以上がインストール済み
  - SSH/SSM等でアクセス可能

- **Datadog Agentのインストール** (未インストールの場合):
  ```bash
  DD_API_KEY=<YOUR_DATADOG_API_KEY> DD_SITE="datadoghq.com" bash -c "$(curl -L https://s3.amazonaws.com/dd-agent/scripts/install_script_agent7.sh)"
  ```

### 3. 必要なツール
- **Terraform**: バージョン 1.0 以上
- **AWS CLI**: 適切な認証情報が設定済み
- **SSH Client**: VyOSルーターへの接続用

### 4. 必要な認証情報
- **AWS認証情報**: AWS CLIで設定済み、またはIAMロール
- **Datadog APIキー**: [Datadog Organization Settings](https://app.datadoghq.com/organization-settings/api-keys)から取得

## クイックスタート

### デプロイ手順

#### 1. **VyOSインフラストラクチャのデプロイ**
```bash
cd vyos
terraform init
terraform plan
terraform apply
```

#### 2. **環境変数の設定**
```bash
# VyOSインスタンスにSSH接続
ssh -i keys/vyos-ssh-key vyos@<VyOS_PUBLIC_IP>

# 環境変数を設定
export DATADOG_AGENT_IP="<YOUR_DATADOG_AGENT_PRIVATE_IP>"
export VYOS_PRIVATE_IP=$(ip route get 1 | awk '{print $7}' | head -1)
```

#### 3. **SNMP v3設定**
```bash
# SNMP設定実行
sudo ./vyos-snmp-v3-setup-fixed.sh
```

#### 4. **NetFlow設定**
```bash
# NetFlow設定実行
sudo ./vyos-netflow-setup.sh
```

#### 5. **Datadog Agent設定**
```bash
# Datadog Agentサーバーで実行

# NDM設定ファイルを編集してVyOSのプライベートIPを設定
sudo cp datadog-ndm-config.yaml /etc/datadog-agent/conf.d/snmp.d/conf.yaml
# ファイル内の<VYOS_PRIVATE_IP>を実際のIPアドレスに置き換える
sudo vi /etc/datadog-agent/conf.d/snmp.d/conf.yaml

# NetFlow設定
sudo cp datadog-netflow-config.yaml /etc/datadog-agent/conf.d/netflow.d/conf.yaml

# Agent設定に追加
sudo cat datadog-agent-config-ndm.yaml >> /etc/datadog-agent/datadog.yaml
sudo cat datadog-agent-config-netflow.yaml >> /etc/datadog-agent/datadog.yaml

# Agent再起動
sudo systemctl restart datadog-agent
```

### テストと確認

#### **SNMP監視テスト**
```bash
# VyOS側でトラップ送信テスト
./test-snmp-trap.sh

# Datadog Agent側で受信確認
./datadog-agent-trap-verification.sh
```

#### **NetFlow監視テスト**
```bash
# VyOS側でNetFlowテスト
./test-netflow.sh

# トラフィック生成
while true; do curl -s http://httpbin.org/get > /dev/null; sleep 10; done
```

## セキュリティ設定

### SNMP v3認証情報（デモ用）

> **⚠️ セキュリティに関する重要な注意事項**
> 
> 以下の認証情報は**学習・検証目的のデモ環境専用**です：
> - このリポジトリに含まれる認証情報は公開されています
> - **本番環境や商用環境では絶対に使用しないでください**
> - 実際の運用では、強力でユニークなパスワードに変更してください
> - パスワードは定期的に変更し、適切に管理してください

**デモ環境用のデフォルト認証情報:**

- **ユーザー名**: `ddagent`
- **認証プロトコル**: SHA
- **認証パスワード**: `datadog123!`
- **プライバシープロトコル**: AES
- **プライバシーパスワード**: `datadog456!`

### ネットワークセキュリティのベストプラクティス

1. **アクセス制限**: VPC内通信に限定し、セキュリティグループで送信元IPを制限
2. **SSH認証**: SSH鍵ベース認証を使用（パスワード認証は無効化）
3. **最小権限の原則**: 必要最小限のポートのみ開放
4. **ログ監視**: CloudWatch Logsで異常なアクセスを監視
5. **定期的な監査**: セキュリティ設定を定期的にレビュー

## トラブルシューティング

### よくある問題と解決方法

#### **SNMP接続エラー**
```bash
# VyOS設定確認
show service snmp v3

# Datadog Agent確認
sudo datadog-agent check snmp
```

#### **NetFlow受信エラー**
```bash
# VyOS NetFlow確認
show system flow-accounting

# Agent NetFlow確認
sudo datadog-agent status | grep -A 10 'NetFlow'
```

#### **トラップ受信エラー**
```bash
# ポート確認
sudo netstat -ulnp | grep -E "(161|162|2055|6343)"

# ログ確認
sudo tail -f /var/log/datadog/agent.log | grep -i -E "(snmp|netflow)"
```

## プロジェクト構成

```
datadog-network-device-monitoring/
├── README.md                    # プロジェクト概要（このファイル）
├── .gitignore                   # Git除外設定
└── vyos/                        # VyOS実装
    ├── README.md                # VyOS固有のドキュメント
    ├── compute.tf               # EC2リソース定義
    ├── main.tf                  # Terraform設定
    ├── variables.tf             # 変数定義
    ├── locals.tf                # ローカル変数
    ├── outputs.tf               # 出力定義
    ├── provider.tf              # プロバイダー設定
    ├── servers.sh               # 初期化スクリプト
    ├── terraform.tfvars.example # 設定例
    ├── vyos-snmp-v3-setup-fixed.sh    # SNMP設定スクリプト
    ├── vyos-netflow-setup.sh          # NetFlow設定スクリプト
    ├── vyos-pre-setup-check.sh        # 事前確認スクリプト
    ├── test-snmp-trap.sh              # SNMPテストスクリプト
    ├── test-netflow.sh                # NetFlowテストスクリプト
    ├── datadog-ndm-config.yaml        # Datadog SNMP設定
    ├── datadog-netflow-config.yaml    # Datadog NetFlow設定
    ├── datadog-agent-config-ndm.yaml  # Agent NDM設定
    ├── datadog-agent-config-netflow.yaml # Agent NetFlow設定
    └── datadog-agent-trap-verification.sh # Agent側確認スクリプト
```

## 参考資料

### Datadog公式ドキュメント
- [Network Device Monitoring](https://docs.datadoghq.com/network_monitoring/devices/)
- [Network Performance Monitoring](https://docs.datadoghq.com/network_monitoring/performance/)
- [NetFlow Monitoring](https://docs.datadoghq.com/network_monitoring/devices/netflow/)
- [SNMP Monitoring](https://docs.datadoghq.com/network_monitoring/devices/snmp_metrics/)

### VyOS公式ドキュメント
- [VyOS Documentation](https://docs.vyos.io/)
- [SNMP Configuration](https://docs.vyos.io/en/latest/configuration/service/snmp.html)
- [NetFlow Configuration](https://docs.vyos.io/en/latest/configuration/system/flow-accounting.html)

### AWS関連
- [AWS VPC Security Best Practices](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Security.html)
- [EC2 Security Groups](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-security-groups.html)