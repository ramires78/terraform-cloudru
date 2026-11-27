variable "project_id" { type = string }
variable "image_id" { type = string }
variable "subnet_id" { type = string }
variable "security_group_id" { type = string }
variable "ssh_public_key_path" { type = string }

variable "auth_key_id" {
  type      = string
  sensitive = true
}

variable "auth_secret" {
  type      = string
  sensitive = true
}

variable "zone" {
  type    = string
  default = "ru.AZ-1"
}

variable "build_flavor" {
  type    = string
  default = "gen-1-2"
}

variable "prod_flavor" {
  type    = string
  default = "gen-1-2"
}

