# Cloud-init config
resource "libvirt_cloudinit_disk" "cloud_init_seed" {
  # Loop
  for_each = var.vms

  name = "${each.value.instance_name}_seed"

  user_data = templatefile("${path.module}/templates/user_data.yml.tftpl", {
    timezone      = each.value.timezone
    username      = var.credentials[each.key].username
    password      = var.credentials[each.key].password
    ssh_key       = trimspace(file(var.credentials[each.key].ssh_key))
    root_password = var.credentials[each.key].root_password
    root_ssh_key  = trimspace(file(var.credentials[each.key].root_ssh_key))
  })

  meta_data = templatefile("${path.module}/templates/meta_data.yml.tftpl", {
    instance_id    = each.value.instance_name
    local_hostname = each.value.instance_name
  })

  network_config = templatefile("${path.module}/templates/network_config.yml.tftpl", {
    ip_address      = each.value.ip_address
    gateway_address = each.value.gateway_address
    dns_servers     = each.value.dns_servers
  })
}


# Cloud-init volume CDROM
resource "libvirt_volume" "cloud_init" {
  for_each = var.vms

  name = "${each.value.instance_name}_cloudinit"
  pool = each.value.network_pool

  create = {
    content = {
      url = libvirt_cloudinit_disk.cloud_init_seed[each.key].path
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
