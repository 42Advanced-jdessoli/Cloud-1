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
	region  = "europe-west1"
	zone    = "europe-west1-b"
}

resource "google_compute_instance" "cloud-a" {
	name = "cloud-a"
	machine_type = "n4a-standard-2"

	boot_disk {
	  initialize_params {
		image = "ubuntu-os-cloud/ubuntu-2204-lts-arm64"
    	type  = "hyperdisk-balanced"
	  }
	}

	network_interface {
	  network = "default"
	  access_config {
		
	  }
	}
}

resource "google_compute_instance" "cloud-b" {
	name = "cloud-b"
	machine_type = "n4a-standard-2"

	boot_disk {
	  initialize_params {
		image = "ubuntu-os-cloud/ubuntu-2204-lts-arm64"
    	type  = "hyperdisk-balanced"
	  }
	}

	network_interface {
	  network = "default"
	  access_config {
		
	  }
	}
}