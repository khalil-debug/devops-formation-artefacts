variable "pve_endpoint" {
  description = "URL de l'API Proxmox"
  type        = string
  default     = "https://192.168.222.2:8006/"
}

variable "pve_api_token" {
  description = "Token API Proxmox au format user@pam!tokenid=secret"
  type        = string
  sensitive   = true
}

variable "pve_node" {
  description = "Nom du nœud Proxmox"
  type        = string
  default     = "proxmox"
}

variable "vm_id" {
  description = "VMID de la VM de test (jetable)"
  type        = number
  default     = 241
}

variable "template_id" {
  description = "VMID du template cloud-init à cloner"
  type        = number
  default     = 9000
}

variable "vm_last_octet" {
  description = "Dernier octet de l'IP statique (192.168.222.X)"
  type        = number
  default     = 241
}

variable "ssh_public_key_file" {
  description = "Chemin du fichier de clé publique SSH à injecter"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}
