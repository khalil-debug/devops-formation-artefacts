output "vm_id" {
  value = proxmox_virtual_environment_vm.test.vm_id
}

output "vm_name" {
  value = proxmox_virtual_environment_vm.test.name
}

output "vm_ip" {
  description = "IP obtenue via le guest agent (peut être vide si l'agent n'est pas prêt)"
  value       = try(proxmox_virtual_environment_vm.test.ipv4_addresses[1][0], "agent-non-pret")
}
