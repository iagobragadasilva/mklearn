# Domain
resource "libvirt_domain" "vm" {
  # Loop
  for_each = var.vms

  # BASIC INFO VM
  name        = each.value.instance_name
  memory      = each.value.memory
  memory_unit = each.value.memory_unit
  vcpu        = each.value.vcpu
  type        = each.value.cpu_type

  os = {
    type         = "hvm"
    type_arch    = "x86_64"
    type_machine = "q35"
    boot_devices = [{
      dev = "hd"
    }]
  }

  cpu = {
    mode = each.value.cpu_mode
  }

  devices = {
    disks = [
      {
        source = {
          volume = {
            pool   = libvirt_volume.vm_disk_overlay[each.key].pool
            volume = libvirt_volume.vm_disk_overlay[each.key].name
          }
        }
        target = {
          dev = "vda"
          bus = "virtio"
        }
        driver = {
          type = "qcow2"
        }
      },
      {
        device = "cdrom"
        source = {
          volume = {
            pool   = libvirt_volume.cloud_init[each.key].pool
            volume = libvirt_volume.cloud_init[each.key].name
          }
        }
        target = {
          dev = "sda"
          bus = "sata"
        }
      }
    ]
    interfaces = [
      {
        model = {
          type = "virtio"
        }
        source = {
          network = {
            network = "default"
          }
        }
      }
    ]
    graphics = [
      {
        vnc = {
          auto_port = true
          listen    = "127.0.0.1"
        }
      }
    ]
  }

  running = var.global_running ? each.value.running : false
}

