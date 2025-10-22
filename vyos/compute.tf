#------------------------------------------------------------------------------
# Data Sources
#------------------------------------------------------------------------------

# 現在のAWSアカウント情報を取得
data "aws_caller_identity" "current" {}

# 最新のVyOS AMIを取得
data "aws_ami" "vyos" {
  most_recent = true
  owners      = ["679593333241"] # aws-marketplace

  filter {
    name   = "name"
    values = ["VyOS*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# アベイラビリティーゾーン情報を取得
data "aws_availability_zones" "available" {
  state = "available"
}

#------------------------------------------------------------------------------
# SSH Key Pair Management
#------------------------------------------------------------------------------

# SSH キーペアの生成
resource "tls_private_key" "vyos" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# プライベートキーファイルの作成
resource "local_sensitive_file" "vyos_private_key" {
  content  = tls_private_key.vyos.private_key_pem
  filename = "${path.module}/keys/vyos-ssh-key"

  file_permission = "0600"

  provisioner "local-exec" {
    command = "mkdir -p ${path.module}/keys"
  }

  depends_on = [tls_private_key.vyos]
}

# パブリックキーファイルの作成
resource "local_file" "vyos_public_key" {
  content  = tls_private_key.vyos.public_key_openssh
  filename = "${path.module}/keys/vyos-ssh-key.pub"

  file_permission = "0644"

  depends_on = [tls_private_key.vyos]
}

# AWS Key Pairの登録
resource "aws_key_pair" "vyos" {
  key_name   = "${local.common_name}-vyos-ssh-key"
  public_key = local_file.vyos_public_key.content

  tags = merge(
    local.common_tags,
    {
      "Name" = "${local.common_name}-vyos-ssh-key"
    },
  )
}

#------------------------------------------------------------------------------
# Elastic IP
#------------------------------------------------------------------------------

resource "aws_eip" "vyos" {
  tags = merge(
    local.common_tags,
    {
      "Name" = "${local.common_name}-vyos"
    },
  )
}

resource "aws_eip_association" "vyos" {
  instance_id   = aws_instance.vyos.id
  allocation_id = aws_eip.vyos.id

  depends_on = [aws_instance.vyos, aws_eip.vyos]
}

resource "aws_instance" "vyos" {
  ami                  = data.aws_ami.vyos.id
  instance_type        = var.vyos_instance_type # 検証用途に最適化（2 vCPU, 2 GB RAM）
  subnet_id            = var.public_subnet_id
  key_name             = aws_key_pair.vyos.key_name
  iam_instance_profile = var.iam_instance_profile_name

  root_block_device {
    volume_size = var.vyos_volume_size # 検証用途に最適化（20GB）
    volume_type = "gp3"
  }

  user_data = templatefile("./servers.sh", {
    COMMON_PUBLIC_KEY  = tls_private_key.vyos.public_key_openssh
    COMMON_PRIVATE_KEY = tls_private_key.vyos.private_key_openssh
    PUBLIC_ENDPOINT    = aws_eip.vyos.public_ip
  })

  vpc_security_group_ids = var.security_group_ids

  tags = merge(
    local.common_tags,
    {
      "Name" = "${local.common_name}-vyos"
    },
  )
}
