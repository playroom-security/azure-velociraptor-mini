################################################################################
# Module: windows_vm
#
# Responsibilities:
#   - Windows Server 2022 Datacenter Gen2 virtual machine (Velociraptor client)
#   - CustomScriptExtension that bootstraps WinRM HTTPS with a self-signed
#     certificate so Ansible can connect via pywinrm after provisioning
#   - Premium SSD OS disk
#
# WinRM approach:
#   The azurerm_windows_virtual_machine resource's built-in `winrm_listener`
#   block for HTTPS requires a Key Vault certificate URL at creation time —
#   which we don't have for a self-signed cert. Instead we omit that block
#   entirely and let the CustomScriptExtension create the self-signed cert
#   and bind the WinRM HTTPS listener (port 5986) via PowerShell post-boot.
################################################################################

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }
}

# ── Windows VM ────────────────────────────────────────────────────────────────

resource "azurerm_windows_virtual_machine" "this" {
  name                = "vm-${var.prefix}-ct"
  location            = var.location
  resource_group_name = var.resource_group_name
  size                = var.vm_size
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  tags                = var.tags

  network_interface_ids = [var.nic_id]

  os_disk {
    name                 = "osdisk-${var.prefix}-client"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = var.os_disk_size_gb
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-datacenter-g2"
    version   = "latest"
  }

}

# ── WinRM Bootstrap Extension ─────────────────────────────────────────────────
#
# Runs immediately after VM creation. Performs four steps:
#   1. Enable PS Remoting and configure WinRM service settings
#   2. Create a self-signed TLS certificate in the local machine cert store
#   3. Create a WinRM HTTPS listener bound to that certificate
#   4. Open Windows Firewall for port 5986 (WinRM HTTPS)
#
# After this extension completes, Ansible can connect via:
#   ansible_connection=winrm  ansible_winrm_transport=basic
#   ansible_winrm_server_cert_validation=ignore  ansible_port=5986

resource "azurerm_virtual_machine_extension" "winrm_bootstrap" {
  name                 = "WinRM-Bootstrap"
  virtual_machine_id   = azurerm_windows_virtual_machine.this.id
  publisher            = "Microsoft.Compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"
  tags                 = var.tags

  # Each command is a separate PowerShell invocation to keep error handling clear
  settings = jsonencode({
    commandToExecute = join(" && ", [

      # Step 1 — Enable PS Remoting and allow Basic auth over HTTPS
      "powershell -NonInteractive -ExecutionPolicy Unrestricted -Command \"Enable-PSRemoting -Force; Set-Item WSMan:\\localhost\\Service\\Auth\\Basic $true; Set-Item WSMan:\\localhost\\Service\\AllowUnencrypted $false; Set-Item WSMan:\\localhost\\Service\\Auth\\CredSSP $false\"",

      # Step 2 & 3 — Create self-signed cert and bind it to the WinRM HTTPS listener
      "powershell -NonInteractive -ExecutionPolicy Unrestricted -Command \"$cert = New-SelfSignedCertificate -DnsName $env:COMPUTERNAME -CertStoreLocation Cert:\\LocalMachine\\My -NotAfter (Get-Date).AddYears(5); $thumb = $cert.Thumbprint; Remove-WSManInstance winrm/config/Listener -SelectorSet @{Address='*';Transport='HTTPS'} -ErrorAction SilentlyContinue; New-Item -Path WSMan:\\localhost\\Listener -Transport HTTPS -Address * -CertificateThumbPrint $thumb -Force\"",

      # Step 4 — Open Windows Firewall
      "powershell -NonInteractive -ExecutionPolicy Unrestricted -Command \"Remove-NetFirewallRule -Name WinRM-HTTPS -ErrorAction SilentlyContinue; New-NetFirewallRule -Name WinRM-HTTPS -DisplayName 'WinRM HTTPS (Ansible)' -Protocol TCP -LocalPort 5986 -Action Allow -Direction Inbound -Enabled True\""
    ])
  })

  depends_on = [azurerm_windows_virtual_machine.this]
}
