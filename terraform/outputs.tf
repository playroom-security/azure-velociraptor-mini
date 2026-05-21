################################################################################
# Root Outputs — Velociraptor on Azure
#
# All values are sourced from child module outputs, keeping the root module
# as a simple passthrough for anything consumers need to see.
################################################################################

# ── Resource Group ────────────────────────────────────────────────────────────

output "resource_group_name" {
  description = "Name of the Azure Resource Group."
  value       = module.resource_group.name
}

output "deployment_suffix" {
  description = "Random suffix appended to resource names in this deployment."
  value       = module.resource_group.suffix
}

# ── Velociraptor Server (Linux VM) ────────────────────────────────────────────

output "server_public_ip" {
  description = "Public IP of the Velociraptor server."
  value       = module.networking.server_public_ip
}

output "server_agw_public_ip" {
  description = "Public IP of the Application Gateway used for TLS termination."
  value       = module.networking.server_agw_public_ip
}

output "server_lb_public_ip" {
  description = "Public IP of the Azure Load Balancer for Velociraptor server traffic."
  value       = module.networking.server_lb_public_ip
}

output "server_private_ip" {
  description = "Private IP of the Velociraptor server."
  value       = module.networking.server_private_ip
}

output "server_vm_name" {
  description = "Name of the Linux server VM."
  value       = module.linux_vm.vm_name
}

output "server_ssh_command" {
  description = "Ready-to-use SSH command for the Linux server."
  value       = "ssh -i ${var.ssh_private_key_path} ${module.linux_vm.admin_username}@${module.networking.server_public_ip}"
}

output "server_fqdn" {
  description = "Fully-qualified domain name of the Velociraptor server (if DNS enabled)."
  value       = var.dns_zone_name != "" ? module.dns[0].server_fqdn : null
}

output "velociraptor_gui_url" {
  description = "Velociraptor Admin GUI URL (use DNS or load balancer when enabled, otherwise server IP)."
  value       = var.dns_zone_name != "" ? "https://${module.dns[0].server_fqdn}:${var.velociraptor_gui_port}" : (var.application_gateway_enabled ? "https://${module.networking.server_agw_public_ip}" : (var.load_balancer_enabled ? "https://${module.networking.server_lb_public_ip}:${var.velociraptor_gui_port}" : "https://${module.networking.server_public_ip}:${var.velociraptor_gui_port}"))
}

output "velociraptor_gui_url_by_ip" {
  description = "Velociraptor Admin GUI URL using public IP (fallback if DNS unavailable)."
  value       = "https://${module.networking.server_public_ip}:${var.velociraptor_gui_port}"
}

# ── Velociraptor Client (Windows VM) ─────────────────────────────────────────

output "client_public_ip" {
  description = "Public IP of the Windows client VM."
  value       = module.networking.client_public_ip
}

output "client_private_ip" {
  description = "Private IP of the Windows client VM."
  value       = module.networking.client_private_ip
}

output "client_vm_name" {
  description = "Name of the Windows client VM."
  value       = module.windows_vm.vm_name
}

output "client_fqdn" {
  description = "Fully-qualified domain name of the Velociraptor client (if DNS enabled)."
  value       = var.dns_zone_name != "" && var.create_client_dns_record ? module.dns[0].client_fqdn : null
}

output "client_rdp_target" {
  description = "RDP connection target (host:port) for the Windows client VM."
  value       = "${module.networking.client_public_ip}:3389"
}

# ── Next Steps ────────────────────────────────────────────────────────────────

output "next_steps" {
  description = "Post-provisioning instructions."
  value       = <<-EOT

  ╔══════════════════════════════════════════════════════════════════╗
  ║          Velociraptor — Azure Infrastructure Ready               ║
  ╚══════════════════════════════════════════════════════════════════╝

  ansible/inventory.ini has been written automatically.

  STEP 1 — Wait ~2 min for the WinRM extension to finish, then:

    cd ../ansible

    # Configure the Velociraptor SERVER (Linux)
    ansible-playbook deploy_server.yml

    # Deploy the Velociraptor CLIENT (Windows)
    ansible-playbook deploy_client.yml

  STEP 2 — Open the Admin GUI (accept the self-signed cert):
    ${var.dns_zone_name != "" ? "https://${module.dns[0].server_fqdn}:${var.velociraptor_gui_port}" : (var.load_balancer_enabled ? "https://${module.networking.server_lb_public_ip}:${var.velociraptor_gui_port}" : "https://${module.networking.server_public_ip}:${var.velociraptor_gui_port}")}

  STEP 3 — SSH to server:
    ssh -i ${var.ssh_private_key_path} ${module.linux_vm.admin_username}@${module.networking.server_public_ip}

  STEP 4 — RDP to Windows client:
    ${module.networking.client_public_ip}:3389  (user: ${module.windows_vm.admin_username})

  EOT
}
