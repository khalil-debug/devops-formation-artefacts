# Reproduction complète de l'environnement de formation (10 VMs fdo-*)
# Miroir IaC de l'infra réellement provisionnée. Ne touche PAS aux VMs 100-113
# (autres projets). Suppose que le template cloud-init 9000 existe déjà.
terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.66"
    }
  }
}

provider "proxmox" {
  endpoint = var.pve_endpoint
  api_token = var.pve_api_token
  insecure = true # certificat auto-signé (lab uniquement)
}

locals {
  vms = {
    "fdo-bastion"    = { vmid = 200, cores = 2, memory = 4096, disk = 40, octet = 200 }
    "fdo-git"        = { vmid = 201, cores = 4, memory = 8192, disk = 80, octet = 201 }
    "fdo-jenkins"    = { vmid = 202, cores = 2, memory = 4096, disk = 40, octet = 202 }
    "fdo-docker"     = { vmid = 203, cores = 2, memory = 4096, disk = 50, octet = 203 }
    "fdo-k8s-server" = { vmid = 210, cores = 2, memory = 4096, disk = 40, octet = 210 }
    "fdo-k8s-agent1" = { vmid = 211, cores = 2, memory = 6144, disk = 50, octet = 211 }
    "fdo-k8s-agent2" = { vmid = 212, cores = 2, memory = 6144, disk = 50, octet = 212 }
    "fdo-target1"    = { vmid = 221, cores = 1, memory = 2048, disk = 20, octet = 221 }
    "fdo-target2"    = { vmid = 222, cores = 1, memory = 2048, disk = 20, octet = 222 }
    "fdo-vault"      = { vmid = 230, cores = 2, memory = 4096, disk = 30, octet = 230 }
  }
}

resource "proxmox_virtual_environment_vm" "fdo" {
  for_each  = local.vms
  name      = each.key
  node_name = var.pve_node
  vm_id     = each.value.vmid
  tags      = ["formation-devops"]

  clone {
    vm_id = var.template_id
    full  = true
  }

  cpu {
    cores = each.value.cores
    type  = "host"
  }
  memory {
    dedicated = each.value.memory
  }
  agent {
    enabled = true
  }
  disk {
    datastore_id = "local-lvm"
    interface    = "scsi0"
    size         = each.value.disk
  }

  initialization {
    ip_config {
      ipv4 {
        address = "192.168.222.${each.value.octet}/24"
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
