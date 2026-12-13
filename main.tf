variable "admin_cidr" {
  type = string
}

variable "ssh_key_path" {
  type    = string
  default = "~/.ssh/dz4_yandex.pub"
}

variable "temporary_ssh" {
  type    = bool
  default = false
}

data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2204-lts"
}

resource "yandex_vpc_network" "main" {
  name = "dz4-tf-network"
}

resource "yandex_vpc_subnet" "main" {
  name           = "dz4-tf-subnet"
  zone           = "ru-central1-a"
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = ["10.20.0.0/24"]
}

resource "yandex_vpc_subnet" "backend_d" {
  name           = "dz4-tf-subnet-d"
  zone           = "ru-central1-d"
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = ["10.20.1.0/24"]
}

resource "yandex_vpc_subnet" "backend_e" {
  name           = "dz4-tf-subnet-e"
  zone           = "ru-central1-e"
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = ["10.20.2.0/24"]
}

resource "yandex_vpc_security_group" "alb" {
  name       = "dz4-tf-alb-sg"
  network_id = yandex_vpc_network.main.id

  ingress {
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    protocol          = "TCP"
    port              = 30080
    predefined_target = "loadbalancer_healthchecks"
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "backend" {
  name       = "dz4-tf-backend-sg"
  network_id = yandex_vpc_network.main.id

  ingress {
    protocol          = "TCP"
    port              = 8080
    security_group_id = yandex_vpc_security_group.alb.id
  }

  dynamic "ingress" {
    for_each = var.temporary_ssh ? [var.admin_cidr] : []
    content {
      protocol       = "TCP"
      port           = 22
      v4_cidr_blocks = [ingress.value]
    }
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_compute_instance" "backend" {
  count       = 2
  name        = "dz4-tf-vm${count.index + 1}"
  zone        = ["ru-central1-d", "ru-central1-e"][count.index]
  platform_id = "standard-v3"

  resources {
    cores         = 2
    memory        = 2
    core_fraction = 20
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = 10
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id          = [yandex_vpc_subnet.backend_d.id, yandex_vpc_subnet.backend_e.id][count.index]
    nat                = var.temporary_ssh && count.index == 0
    security_group_ids = [yandex_vpc_security_group.backend.id]
  }

  metadata = {
    serial-port-enable = "1"
    ssh-keys           = "ubuntu:${trimspace(file(pathexpand(var.ssh_key_path)))}"
    user-data = templatefile("${path.module}/cloud-init.yaml.tftpl", {
      ssh_key     = trimspace(file(pathexpand(var.ssh_key_path)))
      server_name = "server${count.index + 1}"
    })
  }
}