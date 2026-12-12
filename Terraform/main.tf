terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

# One VM per name in var.instances
resource "google_compute_instance" "vm" {
  for_each     = toset(var.instances)
  name         = each.key
  machine_type = var.machine_type
  tags         = ["cloud1-web"]

  boot_disk {
    initialize_params {
      image = var.image
      type  = var.disk_type
    }
  }

  network_interface {
    network = "default"
    # ephemeral public IP, without it the VM only has a private IP in the Google network
    access_config {}
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${var.ssh_public_key}"
  }
}

# Open HTTP/HTTPS to VMs tagged cloud1-web
# (SSH is already allowed by the default network's default-allow-ssh rule)
resource "google_compute_firewall" "web" {
  name          = "cloud1-web"
  # any IPV4 adress can access ports 80 and 443
  network       = "default"
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["cloud1-web"]

  allow {
    protocol = "tcp"
    ports    = var.web_ports
  }
}
