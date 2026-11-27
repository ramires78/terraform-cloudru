terraform {
  required_providers {
    cloudru = {
      source  = "cloudru/cloud"
      version = "~> 2.1.7"
    }
  }
}

provider "cloudru" {
  project_id  = var.project_id
  auth_key_id = var.auth_key_id
  auth_secret = var.auth_secret
  endpoints = {
    iam_endpoint     = "iam.api.cloud.ru:443"
    compute_endpoint = "compute.api.cloud.ru:443"
  }
}

# Диск сборочного сервера.
resource "cloudru_evolution_compute_disk" "build" {
  project_id           = var.project_id
  name                 = "tf-build-disk"
  zone_identifier      = { name = var.zone }
  disk_type_identifier = { name = "SSD" }
  size                 = 20
  bootable             = true
  image_id             = var.image_id
  encrypted            = false
  readonly             = false
  shared               = false
}

# Диск продового сервера.
resource "cloudru_evolution_compute_disk" "prod" {
  project_id           = var.project_id
  name                 = "tf-prod-disk"
  zone_identifier      = { name = var.zone }
  disk_type_identifier = { name = "SSD" }
  size                 = 20
  bootable             = true
  image_id             = var.image_id
  encrypted            = false
  readonly             = false
  shared               = false
}

# Сеть сборочного сервера.
resource "cloudru_evolution_compute_interface" "build" {
  project_id                 = var.project_id
  name                       = "tf-build-network"
  zone_identifier            = { name = var.zone }
  subnet_id                  = var.subnet_id
  interface_security_enabled = true
  security_groups_identifiers = {
    value = [{ id = var.security_group_id }]
  }
  external_ip_specs = { new_external_ip = true }
  type              = "INTERFACE_TYPE_REGULAR"
}

# Сеть продового сервера.
resource "cloudru_evolution_compute_interface" "prod" {
  project_id                 = var.project_id
  name                       = "tf-prod-network"
  zone_identifier            = { name = var.zone }
  subnet_id                  = var.subnet_id
  interface_security_enabled = true
  security_groups_identifiers = {
    value = [{ id = var.security_group_id }]
  }
  external_ip_specs = { new_external_ip = true }
  type              = "INTERFACE_TYPE_REGULAR"
}

# Здесь будем собирать Java.
resource "cloudru_evolution_compute_vm" "build" {
  project_id        = var.project_id
  name              = "tf-build"
  zone_identifier   = { name = var.zone }
  flavor_identifier = { name = var.build_flavor }
  disk_identifiers  = [{ disk_id = cloudru_evolution_compute_disk.build.id }]
  network_interfaces = [{
    interface_id = cloudru_evolution_compute_interface.build.id
  }]
  cloud_init_userdata = base64encode(templatefile("${path.module}/cloud-init.yaml.tpl", {
    ssh_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
  }))
}

# Здесь будем запускать Java.
resource "cloudru_evolution_compute_vm" "prod" {
  project_id        = var.project_id
  name              = "tf-prod"
  zone_identifier   = { name = var.zone }
  flavor_identifier = { name = var.prod_flavor }
  disk_identifiers  = [{ disk_id = cloudru_evolution_compute_disk.prod.id }]
  network_interfaces = [{
    interface_id = cloudru_evolution_compute_interface.prod.id
  }]
  cloud_init_userdata = base64encode(templatefile("${path.module}/cloud-init.yaml.tpl", {
    ssh_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
  }))
}

output "build_ip" {
  value = cloudru_evolution_compute_interface.build.external_ip.ip_address
}

output "prod_ip" {
  value = cloudru_evolution_compute_interface.prod.external_ip.ip_address
}

