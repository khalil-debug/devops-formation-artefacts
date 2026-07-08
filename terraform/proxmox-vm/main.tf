# Lab 35 — provisionnement d'une VM sur Proxmox (provider bpg/proxmox)
terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.66"
    }
  }
}

provider "proxmox" {
  endpoint  = var.pve_endpoint
  api_token = var.pve_api_token
  insecure  = true # certificat auto-signé (lab uniquement)
}

# VM de test jetable, clonée depuis le template cloud-init (VMID 9000).
# VMID dans la plage 240-249 réservée aux labs → ne touche ni aux VMs 100-113
# (autres projets) ni à l'environnement de formation 200-230.
resource "proxmox_virtual_environment_vm" "test" {
  name      = "tf-lab-test"
  node_name = var.pve_node
  vm_id     = var.vm_id
  tags      = ["formation-devops", "lab35"]

  clone {
    vm_id = var.template_id
    full  = true
  }

  cpu {
    cores = 2
    type  = "host"
  }
  memory {
    dedicated = 2048
  }
  agent {
    enabled = true
  }

  initialization {
    ip_config {
      ipv4 {
        address = "192.168.222.${var.vm_last_octet}/24"
        gateway = "192.168.222.254"
      }
    }
    dns {
      servers = ["8.8.8.8", "1.1.1.1"]
    }
    user_account {
      username = "devops"
      keys     = [trimspace(file(var.ssh_public_key_file))]
    }
  }
}

output "vm_ip" {
  value = "192.168.222.${var.vm_last_octet}"
}
