variable "project_id" {
  description = "Google Cloud project ID"
  type        = string
}

variable "instances" {
  description = "VM names, one per server (matching Ansible inventory)"
  type        = list(string)
  default     = ["cloud-1", "cloud-2", "cloud-3"]
}

variable "region" {
  type    = string
  default = "europe-west1"
}

variable "zone" {
  type    = string
  default = "europe-west1-b"
}

variable "machine_type" {
  type    = string
  default = "n4a-standard-2"
}

variable "image" {
  type    = string
  default = "ubuntu-os-cloud/ubuntu-2204-lts-arm64"
}

variable "disk_type" {
  description = "n4a needs hyperdisk-balanced; e2 machines use pd-balanced"
  type        = string
  default     = "hyperdisk-balanced"
}

variable "ssh_user" {
  description = "User created on the VMs, used by Ansible"
  type        = string
  default     = "cloud1"
}

variable "ssh_public_key" {
  description = "Public key content authorized for ssh_user"
  type        = string
}

variable "web_ports" {
  type    = list(string)
  default = ["80", "443"]
}
