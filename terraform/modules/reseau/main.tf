# Module réseau réutilisable (Lab 37) — démonstration locale (docker network)
terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

resource "docker_network" "this" {
  name = "${var.name}-net"
  ipam_config {
    subnet = var.cidr
  }
}
