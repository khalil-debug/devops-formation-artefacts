variable "name" {
  description = "Préfixe de nommage du réseau"
  type        = string
}

variable "cidr" {
  description = "Plage CIDR du sous-réseau"
  type        = string
  default     = "10.10.0.0/24"
}
