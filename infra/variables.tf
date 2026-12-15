variable "cloud_id" {
  description = "Yandex Cloud ID. Overridden by TF_VAR_cloud_id."
  type        = string
}

variable "folder_id" {
  description = "Yandex Cloud folder ID. Overridden by TF_VAR_folder_id."
  type        = string
}

variable "zone" {
  description = "Yandex Cloud availability zone."
  type        = string
  default     = "ru-central1-a"
}

variable "ssh_public_key" {
  description = "SSH public key for VM access. Overridden by TF_VAR_ssh_public_key."
  type        = string
}

variable "ssh_user" {
  description = "SSH user created on the VMs."
  type        = string
  default     = "ubuntu"
}

variable "image_family" {
  description = "Yandex Cloud image family for the VMs."
  type        = string
  default     = "ubuntu-2204-lts"
}