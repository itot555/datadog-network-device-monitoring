#------------------------------------------------------------------------------
# SSH Key Outputs
#------------------------------------------------------------------------------

output "vyos_public_key_openssh" {
  description = "value of the public key in OpenSSH format"
  value       = tls_private_key.vyos.public_key_openssh
}

output "vyos_private_key_openssh" {
  description = "value of the private key in OpenSSH format"
  value       = tls_private_key.vyos.private_key_openssh
  sensitive   = true
}

output "ssh_key_pair_name" {
  description = "作成されたSSHキーペア名"
  value       = aws_key_pair.vyos.key_name
}

#------------------------------------------------------------------------------
# Bastion Server Outputs
#------------------------------------------------------------------------------

output "vyos_public_ip" {
  description = "VyosサーバーのパブリックIP"
  value       = aws_eip.vyos.public_ip
}

output "vyos_private_ip" {
  description = "VyosサーバーのプライベートIP"
  value       = aws_instance.vyos.private_ip
}

output "vyos_instance_id" {
  description = "VyosサーバーのインスタンスID"
  value       = aws_instance.vyos.id
}

output "vyos_availability_zone" {
  description = "Vyosサーバーのアベイラビリティゾーン"
  value       = aws_instance.vyos.availability_zone
}

output "vyos_instance_type" {
  description = "Vyosサーバーのインスタンスタイプ"
  value       = aws_instance.vyos.instance_type
}

#------------------------------------------------------------------------------
# Connection Information
#------------------------------------------------------------------------------

output "ssh_connection_string" {
  description = "SSH接続コマンド"
  value       = "ssh -i keys/vyos-ssh-key vyos@${aws_eip.vyos.public_ip}"
}