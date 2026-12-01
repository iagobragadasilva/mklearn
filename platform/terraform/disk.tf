# Disk base img
resource "libvirt_volume" "vm_disk" {
  # Loop
  for_each = var.vms

  name = "${each.value.instance_name}_base.qcow2"
  pool = each.value.network_pool

  create = {
    content = {
      url = each.value.disk_path
    }
  }

  target = {
    permissions = {
      owner = "64055" # libvirt-qemu
      group = "993"   # kvm
      mode  = "0600"
    }
  }
}

resource "libvirt_volume" "vm_disk_overlay" {
  # Loop
  for_each = var.vms

  name     = "${each.value.instance_name}.qcow2"
  pool     = each.value.network_pool
  capacity = each.value.disk_capacity * 1024 * 1024 * 1024

  backing_store = {
    path = libvirt_volume.vm_disk[each.key].path
    format = {
      type = "qcow2"
    }
  }

  target = {
    format = {
      type = "qcow2"
    }
    permissions = {
      owner = "64055" # libvirt-qemu
      group = "993"   # kvm
      mode  = "0600"
    }
  }
}
