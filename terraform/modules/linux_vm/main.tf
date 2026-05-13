################################################################################
# Module: linux_vm
#
# Responsibilities:
#   - Ubuntu 22.04 LTS Gen2 virtual machine (Velociraptor server)
#   - SSH key authentication only (no password)
#   - cloud-init bootstrap: installs Python3 so Ansible can connect immediately
#   - Premium SSD OS disk
################################################################################

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }
}

resource "azurerm_linux_virtual_machine" "this" {
  name                            = "vm-${var.prefix}-server"
  location                        = var.location
  resource_group_name             = var.resource_group_name
  size                            = var.vm_size
  admin_username                  = var.admin_username
  disable_password_authentication = true
  tags                            = var.tags

  network_interface_ids = [var.nic_id]

  admin_ssh_key {
    username   = var.admin_username
    public_key = file(var.ssh_public_key_path)
  }

  os_disk {
    name                 = "osdisk-${var.prefix}-server"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = var.os_disk_size_gb
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # cloud-init: ensure Python3 is present for Ansible before the playbook runs
  custom_data = base64encode(<<-CLOUD_INIT
    #!/bin/bash
    set -euo pipefail
    apt-get update -y
    apt-get install -y python3 python3-pip
    echo "Velociraptor server VM bootstrap complete" > /tmp/bootstrap_done.txt
  CLOUD_INIT
  )
}
