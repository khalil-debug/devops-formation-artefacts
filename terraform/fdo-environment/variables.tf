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

variable "template_id" {
  description = "VMID du template cloud-init Ubuntu 24.04"
  type        = number
  default     = 9000
}

variable "ssh_public_key_file" {
  description = "Chemin du fichier de clé publique SSH injectée dans les VMs"
  type        = string
  default     = "../../../infra-secrets/fdo_ed25519.pub"
}
