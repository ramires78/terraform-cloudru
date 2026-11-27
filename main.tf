# Подключаем провайдер Cloud.ru для работы с облаком.
terraform {
  required_providers {
    cloudru = {
      source  = "cloudru/cloud"
      version = "~> 2.1.7"
    }
  }
}

# Указываем данные для подключения к Cloud.ru.
provider "cloudru" {
  project_id  = var.project_id
  auth_key_id = var.auth_key_id
  auth_secret = var.auth_secret

  endpoints = {
    iam_endpoint     = "iam.api.cloud.ru:443"
    compute_endpoint = "compute.api.cloud.ru:443"
  }
}

# Создаем диск для сборочного сервера.
resource "cloudru_evolution_compute_disk" "build" {
  project_id = var.project_id
  name       = "tf-build-disk"
  zone       = { name = var.zone }
  disk_type  = { name = "SSD" }
  size       = 20
  bootable   = true
  image      = { id = var.image_id }
}

# Создаем диск для продового сервера.
resource "cloudru_evolution_compute_disk" "prod" {
  project_id = var.project_id
  name       = "tf-prod-disk"
  zone       = { name = var.zone }
  disk_type  = { name = "SSD" }
  size       = 20
  bootable   = true
  image      = { id = var.image_id }
}

# Настраиваем сеть для сборочного сервера.
resource "cloudru_evolution_compute_interface" "build" {
  project_id                 = var.project_id
  name                       = "tf-build-network"
  zone                       = { name = var.zone }
  subnet                     = { id = var.subnet_id }
  interface_security_enabled = true
  security_groups            = [{ id = var.security_group_id }]
  type                       = "INTERFACE_TYPE_REGULAR"
}

# Настраиваем сеть для продового сервера.
resource "cloudru_evolution_compute_interface" "prod" {
  project_id                 = var.project_id
  name                       = "tf-prod-network"
  zone                       = { name = var.zone }
  subnet                     = { id = var.subnet_id }
  interface_security_enabled = true
  security_groups            = [{ id = var.security_group_id }]
  type                       = "INTERFACE_TYPE_REGULAR"
}

# Выделяем публичный IP для сборочного сервера.
resource "cloudru_evolution_compute_external_ip" "build" {
  project_id = var.project_id
  name       = "tf-build-ip"
  zone       = { name = var.zone }

  network_interface = {
    id = cloudru_evolution_compute_interface.build.id
  }
}

# Выделяем публичный IP для продового сервера.
resource "cloudru_evolution_compute_external_ip" "prod" {
  project_id = var.project_id
  name       = "tf-prod-ip"
  zone       = { name = var.zone }

  network_interface = {
    id = cloudru_evolution_compute_interface.prod.id
  }
}

# Создаем сервер, на котором будем собирать Java-приложение.
resource "cloudru_evolution_compute_vm" "build" {
  project_id = var.project_id
  name       = "tf-build"
  zone       = { name = var.zone }
  flavor     = { name = var.build_flavor }

  disks = [{
    id = cloudru_evolution_compute_disk.build.id
  }]

  network_interfaces = [{
    id = cloudru_evolution_compute_interface.build.id
  }]

  cloud_init_userdata = base64encode(
    templatefile("${path.module}/cloud-init.yaml.tpl", {
      ssh_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
    })
  )
}

# Создаем сервер, на котором будет работать наше приложение.
resource "cloudru_evolution_compute_vm" "prod" {
  project_id = var.project_id
  name       = "tf-prod"
  zone       = { name = var.zone }
  flavor     = { name = var.prod_flavor }

  disks = [{
    id = cloudru_evolution_compute_disk.prod.id
  }]

  network_interfaces = [{
    id = cloudru_evolution_compute_interface.prod.id
  }]

  cloud_init_userdata = base64encode(
    templatefile("${path.module}/cloud-init.yaml.tpl", {
      ssh_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
    })
  )
}

# Показываем IP сборочного сервера.
output "build_ip" {
  value = cloudru_evolution_compute_external_ip.build.ip_address
}

# Показываем IP продового сервера.
output "prod_ip" {
  value = cloudru_evolution_compute_external_ip.prod.ip_address
}

# Когда обе виртуалки созданы, собираем и запускаем Java.
resource "terraform_data" "deploy" {
  depends_on = [
    cloudru_evolution_compute_vm.build,
    cloudru_evolution_compute_vm.prod,
    cloudru_evolution_compute_external_ip.build,
    cloudru_evolution_compute_external_ip.prod
  ]

  provisioner "local-exec" {
    command = "bash deploy.sh"

    environment = {
      BUILD_IP = cloudru_evolution_compute_external_ip.build.ip_address
      PROD_IP  = cloudru_evolution_compute_external_ip.prod.ip_address
    }
  }
}
