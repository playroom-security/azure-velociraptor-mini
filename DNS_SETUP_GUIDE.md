## Azure DNS Integration for Velociraptor — Production Setup Guide

This guide explains how to configure DNS for your Velociraptor deployment on Azure, enabling:

- ✅ Production-grade domain names (FQDNs) instead of IP addresses
- ✅ SSL/TLS certificate compatibility (replacing self-signed certs)
- ✅ Stable access URLs for clients (survives IP changes)
- ✅ Load balancer/scaling readiness

---

## Architecture

```
┌────────────────────────────────────────────────────────┐
│  Your Domain: example.com                              │
│  (Registered with domain registrar, NS delegated to    │
│   Azure DNS)                                           │
└────────────────────┬─────────────────────────────────┘
                     │
                     ▼
        ┌────────────────────────────┐
        │  Azure DNS Zone            │
        │  (managed in Azure)        │
        │                            │
        │  A velo-server ──→ [PIP]   │
        │  A velo-client ──→ [PIP]   │
        └────────────────────────────┘
                     │
         ┌───────────┴──────────┐
         ▼                      ▼
   Linux VM            Windows VM
   (Server)            (Client)
   8000, 8889          (connects to server)
```

---

## Prerequisites

1. **An existing Azure DNS zone** (you must create this first)
   - This can be in the same RG as Velociraptor or a shared/central RG
   - Create via: `az network dns zone create -g <rg> -n example.com`

2. **Domain delegated to Azure DNS** (one-time setup with your registrar)
   - In Azure Portal: DNS Zone → Nameservers
   - Copy the 4 Azure nameservers
   - Update your domain registrar's NS records to point to Azure

3. **Terraform variables configured** (see below)

---

## Setup Steps

### Step 1: Create or Identify Your Azure DNS Zone

If you don't already have one:

```bash
# Create a new DNS zone in Azure
az network dns zone create \
  --resource-group rg-dns-central \
  --name example.com

# View the nameservers Azure assigned
az network dns zone show \
  --resource-group rg-dns-central \
  --name example.com \
  --query nameServers
```

**Note:** The DNS zone can be in a different RG than Velociraptor (great for centralized DNS management).

### Step 2: Delegate Your Domain to Azure DNS

Update your domain registrar (GoDaddy, NameCheap, Route 53, etc.) with Azure's nameservers:

1. Go to your domain registrar's control panel
2. Find "Nameservers" or "DNS" settings
3. Replace the existing nameservers with the 4 that Azure assigned
4. Save (may take 24-48 hours to fully propagate)

You can verify delegation with:

```bash
nslookup -type=NS example.com
```

### Step 3: Configure terraform.tfvars

In your `terraform.tfvars`, add:

```hcl
# Azure DNS configuration
dns_zone_name                = "example.com"
dns_zone_resource_group_name = "rg-dns-central"    # Or same as velo RG
server_dns_name              = "velo-server"       # Results in: velo-server.example.com
client_dns_name              = "velo-client"
create_client_dns_record     = false                # Usually false; clients connect via server FQDN
load_balancer_enabled        = true                 # Use Azure Load Balancer for GUI and frontend traffic

# Other vars (unchanged)
project_name                 = "velo"
environment                  = "prod"
# ... etc
```

### Step 4: Deploy with Terraform

```bash
cd terraform

# Validate DNS variables
terraform validate

# Plan and review DNS records
terraform plan

# Apply (creates A records for server + optional client)
terraform apply
```

### Step 5: Verify DNS Resolution

```bash
# Test server DNS
nslookup velo-server.example.com

# Should resolve to the server's public IP
```

---

## What Gets Created

When you deploy with DNS enabled, Terraform creates:

| Resource                  | Type     | Target                        |
| ------------------------- | -------- | ----------------------------- |
| `velo-server.example.com` | A Record | Server public IP (8000, 8889) |
| `velo-client.example.com` | A Record | Client public IP (optional)   |

---

## Accessing Your Deployment

### Without DNS (IP-based)

```bash
# GUI
https://<server_public_ip>:8889

# SSH
ssh -i ~/.ssh/id_rsa azureadmin@<server_public_ip>
```

### With DNS (FQDN-based)

```bash
# GUI
https://velo-server.example.com:8889

# SSH
ssh -i ~/.ssh/id_rsa azureadmin@velo-server.example.com
```

Both work, but FQDNs are production-grade and required for SSL/TLS certificates.

---

## Next Steps: SSL/TLS Certificate Setup

With DNS in place, you can now:

1. **Obtain an SSL/TLS certificate** from Let's Encrypt or your CA
   - Use ACME validation with Azure DNS
   - Or use Azure Key Vault integration

2. **Configure Nginx reverse proxy** on the Linux server
   - Terminate SSL/TLS at the proxy
   - Forward clean HTTP to Velociraptor (8889)

3. **Update Velociraptor config** to trust the proxy

Example reverse proxy setup (out of scope for this guide, but follows standard Nginx patterns).

---

## Troubleshooting

### DNS records not resolving

```bash
# Check Azure DNS nameservers are correct
az network dns zone show -g <rg> -n <zone> --query nameServers

# Verify domain registrar points to Azure nameservers
nslookup -type=NS example.com

# Check TTL; may need to wait a few minutes
```

### Terraform apply fails: "DNS zone not found"

- Verify `dns_zone_name` and `dns_zone_resource_group_name` are correct
- Ensure the DNS zone exists in Azure
- Check you have RBAC permissions to the DNS zone RG

### Terraform apply fails: "Insufficient permissions to create A records"

- Ensure your Azure credentials have `DNS Zone Contributor` role in the DNS zone RG
- Or higher: `Owner` or `Contributor` role

```bash
# Grant DNS Zone Contributor role
az role assignment create \
  --assignee <user-email> \
  --role "DNS Zone Contributor" \
  --resource-group <dns-rg>
```

### terraform.tfvars shows: "Sensitive variable not set"

If you're using `terraform.tfvars.example`:

- Copy to `terraform.tfvars`: `cp terraform.tfvars.example terraform.tfvars`
- Update the DNS variables
- `terraform.tfvars` is git-ignored and safe for secrets

---

## Terraform Outputs

After applying, check:

```bash
# View DNS FQDNs
terraform output server_fqdn
terraform output client_fqdn

# View GUI URL (uses FQDN if DNS enabled)
terraform output velociraptor_gui_url

# View IP fallback URL
terraform output velociraptor_gui_url_by_ip
```

---

## Production Readiness Checklist

- [ ] DNS zone created and delegated to Azure
- [ ] `dns_zone_name` set in `terraform.tfvars`
- [ ] DNS resolution verified with `nslookup`
- [ ] Terraform apply succeeded; A records visible in Azure Portal
- [ ] Can resolve `velo-server.example.com` → public IP
- [ ] Can access GUI via FQDN (will show self-signed cert warning initially)
- [ ] Next: Plan SSL/TLS certificate integration
- [ ] Next: Set up Network Security Group rules for port 443 (HTTPS)

---

## Reference: Module Variables

All DNS configuration in root `variables.tf`:

```hcl
variable "dns_zone_name" {
  # Leave empty ("") to skip DNS (IP-only mode)
  # Otherwise: your domain name
}

variable "dns_zone_resource_group_name" {
  # RG containing the DNS zone (may differ from velo RG)
  # Defaults to velo RG if empty
}

variable "server_dns_name" {
  # Subdomain for server; full FQDN = {this}.{dns_zone_name}
  default = "velo-server"
}

variable "client_dns_name" {
  # Subdomain for client; rarely needed
  default = "velo-client"
}

variable "create_client_dns_record" {
  # Usually false; clients connect to server
  default = false
}
```

---

## Questions?

Refer to:

- [Azure DNS Zones Documentation](https://learn.microsoft.com/en-us/azure/dns/dns-zones-records)
- [Terraform azurerm DNS Zone Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/dns_zone)
- [Velociraptor Official Docs](https://docs.velociraptor.app)
