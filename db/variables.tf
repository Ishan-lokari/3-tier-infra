variable "project_id" {
    type = string
    default = "ishan-project-493907"
  
}

variable "region" {
    type = string
    default = "us-central1"
}


variable "db_name" {
  type    = string
  default = "appdb"
}

variable "db_user" {
  type    = string
  default = "appuser"
}

variable "db_password" {
  type      = string
  default = "Pass@123"

}