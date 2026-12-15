resource "yandex_compute_instance" "vm_prod" {
  name        = "vm-prod"
  platform_id = "standard-v3"
  zone        = var.zone

  labels = {
    project = "sausage-store"
    env     = "prod"
  }

  resources {
    cores         = 2
    memory        = 2
    core_fraction = 20
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.sausage.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.prod.id]
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${var.ssh_public_key}"
  }
}

output "vm_prod_name" {
  description = "Prod VM name."
  value       = yandex_compute_instance.vm_prod.name
}

output "vm_prod_external_ip" {
  description = "Prod VM public IP address."
  value       = yandex_compute_instance.vm_prod.network_interface[0].nat_ip_address
}

output "vm_prod_internal_ip" {
  description = "Prod VM internal IP address."
  value       = yandex_compute_instance.vm_prod.network_interface[0].ip_address
}

output "prod_security_group_id" {
  description = "Prod security group ID."
  value       = yandex_vpc_security_group.prod.id
}

output "prod_security_group_name" {
  description = "Prod security group name."
  value       = yandex_vpc_security_group.prod.name
}