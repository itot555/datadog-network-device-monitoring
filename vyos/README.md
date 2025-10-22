# VyOS Network Device Monitoring

このディレクトリには、Datadog Network Device Monitoring (NDM) のテスト環境として使用するVyOSルーターをAWS EC2上にデプロイするためのTerraformコードが含まれています。

> **⚠️ セキュリティに関する注意事項**
> - このドキュメントに記載されているIPアドレスや認証情報は**例・サンプル**です
> - 実際の環境では、自身のネットワーク設定に合わせて適切に変更してください
> - デモ用のパスワードは本番環境では使用しないでください

## アーキテクチャ

- **VyOS EC2インスタンス**: m6i.large インスタンスタイプ
- **AMI**: AWS MarketplaceのVyOS最新版（自動選択）
- **ストレージ**: 50GB GP3 EBSボリューム
- **ネットワーク**: パブリックサブネットに配置、Elastic IP付与
- **セキュリティ**: Bastionおよび HashiStack セキュリティグループを適用

## 前提条件

1. **AWS環境**: 
   - VPC
   - パブリックサブネット
   - セキュリティグループ
   - （オプション）IAMインスタンスプロファイル
2. **AWS認証情報**: 適切なAWS認証情報が設定されていること
3. **Terraform**: バージョン 1.13 以上
4. **VyOS AMIアクセス**: AWS MarketplaceでVyOS AMIへのアクセス権限があること
5. **Datadog Agent**: インストール済みのDatadog Agentサーバー

## ファイル構成

```
vyos/
├── compute.tf          # EC2インスタンス、AMI、SSH キーペア、Elastic IPの定義
├── locals.tf           # 共通タグと命名規則の定義
├── main.tf             # Terraformプロバイダーとリモートステート設定
├── outputs.tf          # 出力値の定義（IP、インスタンス情報、SSH接続情報）
├── provider.tf         # AWSプロバイダー設定（未使用）
├── servers.sh          # VyOSインスタンスの初期化スクリプト
├── terraform.tfvars    # Terraform変数値（現在は空）
├── variables.tf        # 変数定義
└── README.md           # このファイル
```

## デプロイ手順

### 1. 設定ファイルの準備

`terraform.tfvars.example` を `terraform.tfvars` にコピーして編集：

```bash
cp terraform.tfvars.example terraform.tfvars
vi terraform.tfvars
```

必要な変数を設定：
- `vpc_id`: VPC ID
- `public_subnet_id`: パブリックサブネットID
- `security_group_ids`: セキュリティグループIDのリスト

### 2. Terraformの初期化

```bash
cd /path/to/datadog-network-device-monitoring/vyos
terraform init
```

### 3. デプロイ計画の確認

```bash
terraform plan
```

### 4. デプロイの実行

```bash
terraform apply
```

## 接続方法

デプロイ完了後、以下のコマンドでVyOSインスタンスに接続できます：

```bash
# SSH接続（出力されるコマンドを使用）
ssh -i keys/vyos-ssh-key vyos@<PUBLIC_IP>
```

## 出力情報

Terraformは以下の情報を出力します：

- **vyos_public_ip**: VyOSインスタンスのパブリックIP
- **vyos_private_ip**: VyOSインスタンスのプライベートIP
- **vyos_instance_id**: EC2インスタンスID
- **ssh_connection_string**: SSH接続コマンド
- **ssh_key_pair_name**: 作成されたSSHキーペア名

## VyOS設定

### 初期ログイン

> **⚠️ セキュリティ警告**: VyOSの初期パスワードは初回ログイン後すぐに変更してください。

デフォルトユーザー: `vyos`
デフォルトパスワード: `vyos`

**パスワード変更方法**:
```bash
configure
set system login user vyos authentication plaintext-password <NEW_PASSWORD>
commit
save
```

### 基本設定例

```bash
# 設定モードに入る
configure

# インターフェース設定
set interfaces ethernet eth0 address dhcp
set interfaces ethernet eth0 description 'WAN'

# SSH設定
set service ssh port 22

# 設定の保存
commit
save
```

## Datadog NDM設定

### SNMP v3設定（推奨）

セキュリティを考慮したSNMP v3設定を行います。提供されたスクリプトを使用して設定できます：

```bash
# VyOSインスタンスにSSH接続後、設定スクリプトを実行
sudo ./vyos-snmp-v3-setup.sh
```

#### 手動でSNMP v3を設定する場合

```bash
configure

# 既存のSNMP設定をクリア（エラー回避のため）
delete service snmp

# SNMP v3 EngineID設定（必須）
set service snmp v3 engineid '000000000000000000000002'

# SNMP v3 ビュー設定（最初に作成する必要がある）
set service snmp v3 view ddview oid 1

# SNMP v3 グループ設定（ビューを参照）
set service snmp v3 group ddgroup mode 'ro'
set service snmp v3 group ddgroup seclevel 'auth'
set service snmp v3 group ddgroup view 'ddview'

# SNMP v3 ユーザー設定（グループを参照）
set service snmp v3 user ddagent group ddgroup
set service snmp v3 user ddagent auth type sha
set service snmp v3 user ddagent auth plaintext-password 'datadog123!'
set service snmp v3 user ddagent privacy type aes
set service snmp v3 user ddagent privacy plaintext-password 'datadog456!'

# システム情報設定
set service snmp location 'AWS - VyOS Test Environment'

# SNMP listen-address設定 (VyOSのプライベートIPで待ち受け)
set service snmp listen-address <VYOS_PRIVATE_IP> port 161

# SNMP trap-target設定 (Datadog Agentに向けて)
set service snmp v3 trap-target <DATADOG_AGENT_PRIVATE_IP> user ddagent
set service snmp v3 trap-target <DATADOG_AGENT_PRIVATE_IP> auth type sha
set service snmp v3 trap-target <DATADOG_AGENT_PRIVATE_IP> auth plaintext-password 'datadog123!'
set service snmp v3 trap-target <DATADOG_AGENT_PRIVATE_IP> privacy type aes
set service snmp v3 trap-target <DATADOG_AGENT_PRIVATE_IP> privacy plaintext-password 'datadog456!'
set service snmp v3 trap-target <DATADOG_AGENT_PRIVATE_IP> port 162

# インターフェース設定
set interfaces ethernet eth0 description 'WAN Interface for SNMP Monitoring'

# SNMP trap設定をインターフェースに適用
set service snmp trap-source eth0

commit
save
```

#### SNMP v3認証情報（デモ用）

> **⚠️ 注意**: 以下は学習・検証用のサンプル認証情報です。本番環境では強力なパスワードに変更してください。

- **ユーザー名**: `ddagent`
- **認証プロトコル**: SHA
- **認証パスワード**: `datadog123!` ← **本番環境では変更必須**
- **プライバシープロトコル**: AES
- **プライバシーパスワード**: `datadog456!` ← **本番環境では変更必須**

### Datadog Agent設定

Datadog Agentサーバーで以下の設定を行います：

#### 1. **メイン設定ファイル (datadog.yaml) の更新**:
```bash
# datadog.yamlにネットワークデバイス監視設定を追加
sudo cp datadog-agent-config.yaml /tmp/datadog-additions.yaml
sudo cat /tmp/datadog-additions.yaml >> /etc/datadog-agent/datadog.yaml
```

または、手動で `/etc/datadog-agent/datadog.yaml` に以下を追加：
```yaml
network_devices:
  namespace: "vyos-test"
  snmp_traps:
    enabled: true
    port: 162
    community_strings:
      - "public"
    bind_host: 0.0.0.0
    users:
      - user: "ddagent"
        authKey: "datadog123!"
        authProtocol: "SHA"
        privKey: "datadog456!"
        privProtocol: "AES"
```

#### 2. **SNMP設定ファイルの配置**:
```bash
sudo cp datadog-ndm-config.yaml /etc/datadog-agent/conf.d/snmp.d/conf.yaml
```

#### 3. **Datadog Agent再起動**:
```bash
sudo systemctl restart datadog-agent
```

#### 4. **設定確認**:
```bash
# Agent状態確認
sudo datadog-agent status

# SNMP設定確認
sudo datadog-agent check snmp

# ログ確認
sudo tail -f /var/log/datadog/agent.log
```

### 監視メトリクス

以下のメトリクスが収集されます：

- **システム情報**: アップタイム、システム名、説明
- **インターフェース統計**: eth0のトラフィック統計、ステータス
- **CPU使用率**: ユーザー、システムCPU使用率
- **メモリ使用量**: 総メモリ、利用可能メモリ
- **SNMP Trap**: インターフェース状態変化、システムイベント

### 設定確認

```bash
# SNMP設定確認
show service snmp

# SNMP v3ユーザー確認
show service snmp v3

# インターフェース状態確認
show interfaces ethernet eth0

# SNMPテスト（Datadog Agentから実行）
snmpwalk -v3 -u ddagent -a SHA -A datadog123! -x AES -X datadog456! -l authPriv <VYOS_PRIVATE_IP> 1.3.6.1.2.1.1.1.0

# SNMP trap-target設定確認
show service snmp v3 trap-target

# SNMP listen-address確認
show service snmp listen-address

# trap送信テスト（VyOSから実行）
snmptrap -v3 -u ddagent -a SHA -A datadog123! -x AES -X datadog456! -l authPriv <DATADOG_AGENT_PRIVATE_IP>:162 '' 1.3.6.1.4.1.1.1.1

# 自動テストスクリプト実行
./test-snmp-trap.sh
```

## SNMP Trap送信確認

### VyOS側でのTrap送信テスト

1. **自動テストスクリプト実行**:
```bash
# VyOSインスタンスで実行
./test-snmp-trap.sh
```

2. **手動でのTrap送信テスト**:
```bash
# システム起動通知（VyOSから実行）
snmptrap -v3 -u ddagent -a SHA -A datadog123! -x AES -X datadog456! -l authPriv \
    <DATADOG_AGENT_PRIVATE_IP>:162 '' 1.3.6.1.6.3.1.1.5.1 \
    1.3.6.1.2.1.1.3.0 t 12345 \
    1.3.6.1.2.1.1.5.0 s "VyOS-Test-System"

# インターフェース状態変化（VyOSから実行）
snmptrap -v3 -u ddagent -a SHA -A datadog123! -x AES -X datadog456! -l authPriv \
    <DATADOG_AGENT_PRIVATE_IP>:162 '' 1.3.6.1.6.3.1.1.5.4 \
    1.3.6.1.2.1.2.2.1.1.2 i 2 \
    1.3.6.1.2.1.2.2.1.8.2 i 1
```

### Datadog Agent側での受信確認

1. **自動確認スクリプト実行**:
```bash
# Datadog Agentサーバーで実行
./datadog-agent-trap-verification.sh
```

2. **リアルタイムログ監視**:
```bash
# SNMP/Trap関連ログをリアルタイム監視
sudo tail -f /var/log/datadog/agent.log | grep -i -E "(snmp|trap|network)"
```

3. **ポート162の確認**:
```bash
# ポート162でのリスニング確認
sudo netstat -ulnp | grep :162

# パケットキャプチャでTrap受信確認
sudo tcpdump -i any -n port 162
```

4. **Datadog Agent状態確認**:
```bash
# Agent全体の状態
sudo datadog-agent status

# Network Device Monitoring状態
sudo datadog-agent status | grep -A 20 "Network Devices"

# SNMP check実行
sudo datadog-agent check snmp
```

### トラブルシューティング

#### **Trapが送信されない場合**
- VyOSのSNMP設定確認: `show service snmp v3 trap-target`
- ネットワーク接続確認: `ping <DATADOG_AGENT_PRIVATE_IP>`
- SNMP v3認証情報の確認

#### **Trapが受信されない場合**
- Datadog Agentのポート162リスニング確認
- ファイアウォール設定確認
- datadog.yamlのnetwork_devices設定確認
- Datadog Agent再起動: `sudo systemctl restart datadog-agent`

#### **認証エラーの場合**
- SNMP v3ユーザー設定の確認
- 認証キー・プライバシーキーの一致確認
- VyOSとDatadog Agentの設定同期確認

## NetFlow設定

### VyOS NetFlow設定

VyOSでNetFlow v9とsFlowを有効にして、ネットワークトラフィックの詳細分析を行います。

#### 1. **自動設定スクリプト実行**:
```bash
# VyOSインスタンスで実行
./vyos-netflow-setup.sh
```

#### 2. **手動NetFlow設定**:
```bash
configure

# NetFlow設定
set system flow-accounting interface eth0
set system flow-accounting netflow version 9
set system flow-accounting netflow engine-id 1
set system flow-accounting netflow sampling-rate 1000
set system flow-accounting netflow timeout expiry-interval 60
set system flow-accounting netflow timeout max-active-life 3600

# NetFlowサーバー設定 (Datadog Agentに送信)
set system flow-accounting netflow server <DATADOG_AGENT_PRIVATE_IP> port 2055

# sFlow設定 (オプション)
set system flow-accounting sflow agent-address <VYOS_PRIVATE_IP>
set system flow-accounting sflow sampling-rate 1000
set system flow-accounting sflow server <DATADOG_AGENT_PRIVATE_IP> port 6343

commit
save
```

### Datadog Agent NetFlow設定

#### 1. **メイン設定ファイル (datadog.yaml) の更新**:
```bash
# NetFlow設定をdatadog.yamlに追加
sudo cat datadog-agent-netflow-update.yaml >> /etc/datadog-agent/datadog.yaml
```

#### 2. **NetFlow設定ファイルの配置**:
```bash
sudo cp datadog-netflow-config.yaml /etc/datadog-agent/conf.d/netflow.d/conf.yaml
```

#### 3. **Datadog Agent再起動**:
```bash
sudo systemctl restart datadog-agent
```

### NetFlow設定詳細

#### **NetFlow v9設定**
- **ポート**: 2055 (標準NetFlowポート)
- **サンプリングレート**: 1/1000
- **エクスポート間隔**: 60秒
- **フロータイムアウト**: TCP 3600秒、UDP 300秒

#### **sFlow設定**
- **ポート**: 6343 (標準sFlowポート)
- **サンプリングレート**: 1/1000
- **エージェントアドレス**: VyOSのプライベートIP

### NetFlow監視メトリクス

以下の情報が収集されます：

- **フロー統計**: 送信元/宛先IP、ポート、プロトコル
- **トラフィック量**: バイト数、パケット数
- **セッション情報**: 開始/終了時刻、継続時間
- **QoS情報**: ToS/DSCP値
- **インターフェース情報**: 入力/出力インターフェース

### NetFlow確認とテスト

#### 1. **NetFlowテストスクリプト実行**:
```bash
# VyOSインスタンスで実行
./test-netflow.sh
```

#### 2. **Datadog Agent側での確認**:
```bash
# NetFlow状態確認
sudo datadog-agent status | grep -A 10 'NetFlow'

# NetFlowログ確認
sudo tail -f /var/log/datadog/agent.log | grep -i netflow

# ポート確認
sudo netstat -ulnp | grep -E "(2055|6343)"

# パケットキャプチャ
sudo tcpdump -i any -n port 2055
```

#### 3. **トラフィック生成テスト**:
```bash
# 継続的なHTTPトラフィック生成
while true; do curl -s http://httpbin.org/get > /dev/null; sleep 10; done

# 大量データ転送テスト
wget -O /dev/null http://speedtest.ftp.otenet.gr/files/test100k.db

# DNS クエリテスト
for i in {1..100}; do nslookup google.com; done
```

### トラブルシューティング

#### **NetFlowが送信されない場合**
- VyOSのflow-accounting設定確認: `show system flow-accounting`
- インターフェーストラフィック確認: `show interfaces ethernet eth0`
- NetFlowサービス状態確認: `sudo systemctl status uacctd`

#### **Datadog AgentでNetFlowが受信されない場合**
- ポート2055/6343のリスニング確認
- ファイアウォール設定確認
- NetFlow設定ファイルの構文確認
- Datadog Agent再起動

#### **NetFlowデータがDatadog UIに表示されない場合**
- Network Performance Monitoring機能の有効化確認
- データ集約の待機時間（5-10分）
- フィルター設定の確認

## セキュリティ考慮事項

- SSH キーは自動生成され、`keys/` ディレクトリに保存されます
- セキュリティグループにより適切なアクセス制御が適用されます
- プライベートキーは機密情報として扱われます
- NetFlowデータは暗号化されずに送信されるため、信頼できるネットワーク内での使用を推奨

## トラブルシューティング

### よくある問題

1. **AMIアクセス権限エラー**
   - AWS MarketplaceでVyOS AMIを購読していることを確認してください

2. **SSH接続エラー**
   - セキュリティグループでSSH (22番ポート) が許可されていることを確認
   - キーファイルの権限が正しく設定されていることを確認 (`chmod 600`)

3. **変数設定エラー**
   - `terraform.tfvars`ファイルが存在し、必要な変数が設定されていることを確認
   - VPC IDやサブネットIDが正しいことを確認

### ログの確認

```bash
# ユーザーデータスクリプトのログ
sudo tail -f /var/log/user-data.log

# システムログ
sudo journalctl -f
```

## クリーンアップ

リソースを削除する場合：

```bash
terraform destroy
```

## 参考資料

- [VyOS公式ドキュメント](https://docs.vyos.io/)
- [AWS Marketplace - VyOS](https://aws.amazon.com/marketplace/search/results?searchTerms=vyos)
- [Datadog Network Device Monitoring](https://docs.datadoghq.com/network_monitoring/devices/)
- [VyOS SNMP設定ガイド](https://docs.vyos.io/en/latest/configuration/service/snmp.html)

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.13 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.14 |
| <a name="requirement_tls"></a> [tls](#requirement\_tls) | ~> 4.1.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.14.1 |
| <a name="provider_local"></a> [local](#provider\_local) | 2.5.3 |
| <a name="provider_terraform"></a> [terraform](#provider\_terraform) | n/a |
| <a name="provider_tls"></a> [tls](#provider\_tls) | 4.1.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_eip.vyos](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip) | resource |
| [aws_eip_association.vyos](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip_association) | resource |
| [aws_instance.vyos](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/instance) | resource |
| [aws_key_pair.vyos](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/key_pair) | resource |
| [local_file.vyos_public_key](https://registry.terraform.io/providers/hashicorp/local/latest/docs/resources/file) | resource |
| [local_sensitive_file.vyos_private_key](https://registry.terraform.io/providers/hashicorp/local/latest/docs/resources/sensitive_file) | resource |
| [tls_private_key.vyos](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/private_key) | resource |
| [aws_ami.vyos](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ami) | data source |
| [aws_availability_zones.available](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/availability_zones) | data source |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [terraform_remote_state.base](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/data-sources/remote_state) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_region"></a> [region](#input\_region) | The AWS region to deploy to. | `string` | `"ap-northeast-1"` | no |
| <a name="input_vyos_instance_type"></a> [vyos\_instance\_type](#input\_vyos\_instance\_type) | VyOS instance type | `string` | `"t3.small"` | no |
| <a name="input_vyos_volume_size"></a> [vyos\_volume\_size](#input\_vyos\_volume\_size) | VyOS volume size | `number` | `20` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_ssh_connection_string"></a> [ssh\_connection\_string](#output\_ssh\_connection\_string) | SSH接続コマンド |
| <a name="output_ssh_key_pair_name"></a> [ssh\_key\_pair\_name](#output\_ssh\_key\_pair\_name) | 作成されたSSHキーペア名 |
| <a name="output_vyos_availability_zone"></a> [vyos\_availability\_zone](#output\_vyos\_availability\_zone) | Vyosサーバーのアベイラビリティゾーン |
| <a name="output_vyos_instance_id"></a> [vyos\_instance\_id](#output\_vyos\_instance\_id) | VyosサーバーのインスタンスID |
| <a name="output_vyos_instance_type"></a> [vyos\_instance\_type](#output\_vyos\_instance\_type) | Vyosサーバーのインスタンスタイプ |
| <a name="output_vyos_private_ip"></a> [vyos\_private\_ip](#output\_vyos\_private\_ip) | VyosサーバーのプライベートIP |
| <a name="output_vyos_private_key_openssh"></a> [vyos\_private\_key\_openssh](#output\_vyos\_private\_key\_openssh) | value of the private key in OpenSSH format |
| <a name="output_vyos_public_ip"></a> [vyos\_public\_ip](#output\_vyos\_public\_ip) | VyosサーバーのパブリックIP |
| <a name="output_vyos_public_key_openssh"></a> [vyos\_public\_key\_openssh](#output\_vyos\_public\_key\_openssh) | value of the public key in OpenSSH format |
<!-- END_TF_DOCS -->