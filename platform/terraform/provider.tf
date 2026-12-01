terraform {
  required_version = ">= 1.13.9"

  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "0.9.9"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }

  backend "local" {
    path = "${path.module}/state/terraform.tfstate"
  }
}

provider "libvirt" {
  uri = "qemu:///system"
}

