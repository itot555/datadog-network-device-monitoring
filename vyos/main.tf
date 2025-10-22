terraform {
  required_version = ">= 1.13"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.14"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.1.0"
    }
  }
}

# リモートステートの参照（オプション）
# 既存のベースインフラがある場合は以下のコメントを外して使用
# data "terraform_remote_state" "base" {
#   backend = "local"
#   config = {
#     path = "../path/to/base/terraform.tfstate"
#   }
# }
