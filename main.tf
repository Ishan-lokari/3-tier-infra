


provider "google" {
  project     = var.project_id
  region      = var.region
  
}


resource "google_compute_network" "vpc_network" {
  name                    = "my-custom-vpc"
  auto_create_subnetworks = false 
  routing_mode            = "GLOBAL"
  mtu                     = 1460  
}