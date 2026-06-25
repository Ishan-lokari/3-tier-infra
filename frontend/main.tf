terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "7.29.0"
    }
  }
}

provider "google" {
  project     = var.project_id
  region      = var.region
  
}

data "google_compute_network" "vpc_network" {
  name = "my-custom-vpc" 
}

resource "google_compute_subnetwork" "frontend_subnet" {
  name                     = "frontend-subnet"
  ip_cidr_range            = "10.0.1.0/24"
  region                   = "us-central1"
  network                  = data.google_compute_network.vpc_network.id
  private_ip_google_access = true 
}

resource "google_compute_firewall" "allow_ssh" {
  name    = "allow-ssh-frontend"
  network = data.google_compute_network.vpc_network.name

  allow {
    protocol = "tcp"
    ports    = ["22" , "3000", "5000"]
  }
  
  allow {
    protocol = "icmp"
  }


  source_ranges = ["0.0.0.0/0"]
  target_tags = ["frontend-vm"]
}


resource "google_compute_instance" "frontend_vm" {
  name         = "frontend-vm"
  machine_type = "e2-medium"
  zone         = "us-central1-a"
  tags = ["frontend-vm"]
    
  network_interface {
    subnetwork = google_compute_subnetwork.frontend_subnet.id
    access_config {}  
    
  }
  
  boot_disk {
    initialize_params { image = "debian-cloud/debian-12" }
  }
}