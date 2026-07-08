# Lab 34 — provider Docker (portable, sans cloud)
terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_image" "api" {
  name = var.image
}

resource "docker_container" "api" {
  name  = "notes-api-tf"
  image = docker_image.api.image_id
  ports {
    internal = 3000
    external = 3000
  }
}

variable "image" {
  description = "Image de l'API à déployer"
  type        = string
  default     = "192.168.222.100/devops-notes/api:1.0"
}

output "container_name" {
  value = docker_container.api.name
}
