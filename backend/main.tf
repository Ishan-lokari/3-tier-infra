provider "google" {
  project = var.project_id
  region  = var.region
}

locals {
  db_name = var.db_name
  db_password = var.db_password
  db_user = var.db_user
}
data "google_compute_network" "vpc_network" {
  name = "my-custom-vpc"
}

data "google_sql_database_instance" "main" {
  name = "app-db-instance"  
}

resource "google_compute_subnetwork" "backend_subnet" {
  name          = "backend-subnet"
  ip_cidr_range = "10.0.2.0/24"
  region        = "us-central1"
  network       = data.google_compute_network.vpc_network.id
}

resource "google_compute_firewall" "allow_backend" {
  name    = "allow-ssh-backend"
  network = data.google_compute_network.vpc_network.id

  allow {
    protocol = "tcp"
    ports    = ["22", "3000", "5000"]
  }

  allow {
    protocol = "icmp"
  }

  source_ranges = ["10.0.1.0/24"]
  target_tags   = ["backend-vm"]
}

resource "google_compute_instance" "backend_vm" {
  name         = "backend-vm"
  machine_type = "e2-medium"
  zone         = "us-central1-a"
  tags         = ["backend-vm"]

  network_interface {
    subnetwork = google_compute_subnetwork.backend_subnet.id
  }

  
  metadata_startup_script = <<-EOF
    #!/bin/bash
     sed -i 's/\r$//' "$0" || 
     sudo su 
     apt-get update -y
     apt-get install -y postgresql-client
    
    echo "DB_HOST=${data.google_sql_database_instance.main.private_ip_address}" >> /etc/environment
    echo "DB_PORT=5432" >> /etc/environment
    echo "DB_NAME=${local.db_name}"  >> /etc/environment
    echo "DB_USER=${local.db_user}"  >> /etc/environment
    echo "DB_PASSWORD=${local.db_password}"  >> /etc/environment

    
    export PGPASSWORD=${var.db_password}
    psql -h ${data.google_sql_database_instance.main.private_ip_address} \
         -U ${local.db_user} \
         -d ${local.db_name} \
         -c "SELECT 1;" >> /var/log/db-connect-test.log 2>&1
  EOF

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }
}

resource "google_compute_router" "router" {
  name    = "my-router"
  region  = var.region
  network = data.google_compute_network.vpc_network.id

  
}

resource "google_compute_router_nat" "nat" {
  name                               = "my-router-nat"
  router                             = google_compute_router.router.name
  region                             = google_compute_router.router.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}



resource "google_compute_firewall" "allow_iap_ssh" {
  name    = "allow-iap-ssh-backend"
  network = data.google_compute_network.vpc_network.id

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }


  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["backend-vm"]
}
