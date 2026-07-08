output "vm_ips" {
  description = "IP de chaque VM de l'environnement de formation"
  value       = { for k, v in local.vms : k => "192.168.222.${v.octet}" }
}

output "ssh_commands" {
  description = "Commandes SSH prêtes à l'emploi"
  value       = { for k, v in local.vms : k => "ssh -i infra-secrets/fdo_ed25519 devops@192.168.222.${v.octet}" }
}
