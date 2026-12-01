variable "vms" {
  type = map(object({
    # BASIC INFO VM
    instance_name = string
    memory        = number
    memory_unit   = string
    vcpu          = number
    cpu_type      = string
    cpu_mode      = string
    disk_capacity = number
    disk_path     = string
    # TIME
    timezone = string
    # NETWORK
    ip_address      = string
    gateway_address = string
    dns_servers     = string
    network_pool    = string
    # STATE
    running = bool
  }))
}

variable "credentials" {
  type = map(object({
    # USER
    username = string
    password = string
    ssh_key  = string
    # ROOT
    root_password = string
    root_ssh_key  = string
  }))
  sensitive = true
}

variable "global_running" {
  type    = bool
  default = true
}
