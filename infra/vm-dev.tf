resource "yandex_compute_instance" "vm_dev" {
  name        = "vm-dev"
  platform_id = "standard-v3"
  zone        = var.zone

  labels = {
    project = "sausage-store"
    env     = "dev"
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
    subnet_id = yandex_vpc_subnet.sausage.id
    nat       = true
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${var.ssh_public_key}"
  }
}

output "vm_dev_name" {
  description = "Dev VM name."
  value       = yandex_compute_instance.vm_dev.name
}

output "vm_dev_external_ip" {
  description = "Dev VM public IP address."
  value       = yandex_compute_instance.vm_dev.network_interface[0].nat_ip_address
}

output "vm_dev_internal_ip" {
  description = "Dev VM internal IP address."
  value       = yandex_compute_instance.vm_dev.network_interface[0].ip_address
}