provider "google" {
  project = var.project_id
  region  = var.region
}

data "google_compute_network" "vpc_network" {
  name = "my-custom-vpc"
}


resource "google_compute_global_address" "private_ip_range" {
  name          = "private-ip-range"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = data.google_compute_network.vpc_network.id
}


resource "google_service_networking_connection" "vpc_peering" {
  network                 = data.google_compute_network.vpc_network.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip_range.name]
}


resource "google_sql_database_instance" "main" {
  name             = "app-db-instance"
  database_version = "POSTGRES_15"
  region           = var.region

  deletion_protection = false  

  settings {
    tier = "db-f1-micro"  

    ip_configuration {
      ipv4_enabled    = false                              
      private_network = data.google_compute_network.vpc_network.id
    }

    backup_configuration {
      enabled    = false
      
    }

    disk_size       = 20
    disk_type       = "PD_SSD"
    disk_autoresize = true
  }

  depends_on = [google_service_networking_connection.vpc_peering]
}


resource "google_sql_database" "app_db" {
  name     = var.db_name
  instance = google_sql_database_instance.main.name
}

resource "google_sql_user" "app_user" {
  name     = var.db_user
  instance = google_sql_database_instance.main.name
  password = var.db_password
}