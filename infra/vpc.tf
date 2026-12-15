data "yandex_compute_image" "ubuntu" {
  family = var.image_family
}

resource "yandex_vpc_network" "sausage" {
  name = "sausage-store-net"
}

resource "yandex_vpc_subnet" "sausage" {
  name           = "sausage-store-subnet"
  zone           = var.zone
  network_id     = yandex_vpc_network.sausage.id
  v4_cidr_blocks = ["10.10.0.0/24"]
}

resource "yandex_vpc_security_group" "prod" {
  name       = "sausage-store-prod-sg"
  network_id = yandex_vpc_network.sausage.id

  ingress {
    description    = "SSH"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "Vault HTTP"
    protocol       = "TCP"
    port           = 8200
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description    = "Allow all outbound"
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}