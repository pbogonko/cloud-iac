resource "azurerm_virtual_network" "ecommerce-vnet" {
  name                = "ecommerce-vnet-eastus"
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = ["10.0.0.0/16"]
  tags                = var.tags
}

# Subnets
resource "azurerm_subnet" "public-sub" {
  name                 = "dev-public-sub"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.ecommerce-vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_subnet" "private-sub" {
  name                 = "dev-private-sub"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.ecommerce-vnet.name
  address_prefixes     = ["10.0.2.0/24"]

}

# PostgreSQL Flexible Server requires a dedicated delegated subnet.
resource "azurerm_subnet" "postgres-sub" {
  name                 = "dev-postgres-sub"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.ecommerce-vnet.name
  address_prefixes     = ["10.0.5.0/24"]

  delegation {
    name = "postgresql-delegation"

    service_delegation {
      name    = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

resource "azurerm_subnet" "redis-sub" {
  name                 = "dev-redis-sub"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.ecommerce-vnet.name
  address_prefixes     = ["10.0.3.0/24"]
}

resource "azurerm_subnet" "acr-sub" {
  name                 = "dev-acr-sub"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.ecommerce-vnet.name
  address_prefixes     = ["10.0.4.0/24"]
}
resource "azurerm_subnet" "payment_sub" {
  name="payment-sub"
  resource_group_name=var.resource_group_name
  virtual_network_name=azurerm_virtual_network.ecommerce-vnet.name
  address_prefixes = ["10.0.6.0/24"]
  
}
//gateway subnet
resource "azurerm_subnet" "appgw_sub"{
  name="appgw-sub"
  resource_group_name=var.resource_group_name
  virtual_network_name=azurerm_virtual_network.ecommerce-vnet.name
  address_prefixes = ["10.0.7.0/24"]
}

# Network Security Groups
resource "azurerm_network_security_group" "web-sg" { //frontend
  name                = "web-sg"
  resource_group_name = var.resource_group_name
  location            = var.location
}

resource "azurerm_network_security_group" "payment-sg" { //payment
  name                = "payment-sg"
  resource_group_name = var.resource_group_name
  location            = var.location
}

resource "azurerm_network_security_group" "backend-sg" { //backend
  name                = "backend-sg"
  resource_group_name = var.resource_group_name
  location            = var.location
}
resource "azurerm_network_security_group" "redis-sg" { //redis
  name                = "redis-sg"
  resource_group_name = var.resource_group_name
  location            = var.location
}
resource "azurerm_network_security_group" "postgres-sg" {//postgres
name = "postgres-sg"
resource_group_name = var.resource_group_name
location = var.location

  
}
resource "azurerm_network_security_group" "appg-sg"{
  name ="appgw-sg"
  resource_group_name=var.resource_group_name
  location=var.location
}
#app gateway sg

resource "azurerm_network_security_rule" "appgw-sg" {
  name                        = "AllowHTTPInternet"
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "80"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  priority                    = 100
  network_security_group_name = azurerm_network_security_group.appg-sg.name
  resource_group_name         = var.resource_group_name
}

# Security Rules
resource "azurerm_network_security_rule" "allow-http_from_internet" {
  name                        = "AllowHTTPInternet"
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "80"
  source_address_prefix       = "10.0.7.0/24"
  destination_address_prefix  = "*"
  priority                    = 100
  network_security_group_name = azurerm_network_security_group.web-sg.name
  resource_group_name         = var.resource_group_name
}

resource "azurerm_network_security_rule" "allow-loadbalancer_probe" {
  name                        = "AllowLBProbe"
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "80"
  source_address_prefix       = "AzureLoadBalancer"
  destination_address_prefix  = "*"
  priority                    = 110
  network_security_group_name = azurerm_network_security_group.web-sg.name
  resource_group_name         = var.resource_group_name
}
# Private subnet services only allow inbound traffic from the frontend and payment
resource "azurerm_network_security_rule" "backend-internal" {
  name                        = "AllowVNetBackend"
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefixes       = ["10.0.7.0/24","10.0.1.0/24"]
  destination_address_prefix  = "*"
  priority                    = 100
  network_security_group_name = azurerm_network_security_group.backend-sg.name
  resource_group_name         = var.resource_group_name
}

#redis security rule
resource "azurerm_network_security_rule" "allow-redis" {
  name                        = "AllowRedisInternal"
  priority                    = 120
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "6380"        # Standard SSL port for Azure Cache for Redis
  source_address_prefix       = "10.0.2.0/24" //only backend can reach redis
  destination_address_prefix  = "*"
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.redis-sg.name
}

#postgres sg
resource "azurerm_network_security_rule" "postgres-sr" {
  name                        = "AllowpostgresInternal"
  priority                    = 130
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "5432"        
  source_address_prefixes       = ["10.0.2.0/24","10.0.3.0/24"] 
  destination_address_prefix  = "*"
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.postgres-sg.name
}
#payment sg
resource "azurerm_network_security_rule" "payment-sr" {
  name                        = "AllowpaymentInternal"
  priority                    = 140
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"        
  source_address_prefixes       = ["10.0.7.0/24","10.0.1.0/24"]
  destination_address_prefix  = "*"
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.payment-sg.name
}

# NSG Subnet Associations (1 NSG per Subnet)
resource "azurerm_subnet_network_security_group_association" "public-sga" {
  subnet_id                 = azurerm_subnet.public-sub.id
  network_security_group_id = azurerm_network_security_group.web-sg.id
}
#backend association
resource "azurerm_subnet_network_security_group_association" "private-sga" {
  subnet_id                 = azurerm_subnet.private-sub.id
  network_security_group_id = azurerm_network_security_group.backend-sg.id
}
#redis subnet association
resource "azurerm_subnet_network_security_group_association" "redis-sga" {
  subnet_id                 = azurerm_subnet.redis-sub.id
  network_security_group_id = azurerm_network_security_group.redis-sg.id
}
#payment association
resource "azurerm_subnet_network_security_group_association" "payment-sga" {
  subnet_id = azurerm_subnet.payment_sub.id
  network_security_group_id = azurerm_network_security_group.payment-sg.id
  
}
#postgress association
# azure doesnt allow association on postgres
# resource "azurerm_subnet_network_security_group_association" "postgres-sga" {
#   subnet_id = azurerm_subnet.postgres-sub.id
#   network_security_group_id = azurerm_network_security_group.postgres-sg.id
  
# }
#appsg association
resource "azurerm_subnet_network_security_group_association" "appsgw-sga" {
  subnet_id = azurerm_subnet.appgw_sub.id
  network_security_group_id = azurerm_network_security_group.appg-sg.id
  
}
# Public IP (Fixed SKU & Allocation for Standard Load Balancer)
resource "azurerm_public_ip" "public_ip" {
  name                = "frontend-ip"
  allocation_method   = "Static"
  sku                 = "Standard"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}
#payment ip
resource "azurerm_public_ip" "payment_ip" {
  name                = "payment-ip"
  allocation_method   = "Static"
  sku                 = "Standard"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

##gateway
 resource "azurerm_application_gateway" "frontend_gateway" {
  resource_group_name = var.resource_group_name
  location = var.location
  name = "frontend-gateway"
  gateway_ip_configuration {
    name = "gateway-config"
    subnet_id = azurerm_subnet.appgw_sub.id
    
  }

  sku {
    name = "standard"
    tier = "Standardv2"
    capacity = 2
  }

  backend_address_pool {
    name = "backend-addresses"

    
  }

  frontend_port {
    name = "http"
    port = 80
  }
  frontend_ip_configuration {
    name = "frontendIP"
    public_ip_address_id = azurerm_public_ip.public_ip.id
  }

  backend_http_settings {
    name = "http-settings"
    port = 80
    cookie_based_affinity = "Disabled"
    protocol = "Http"
    path = "/http/"
   
 }
  http_listener {
    name                           = "http-listener"
    frontend_ip_configuration_name = "frontendIP"
    frontend_port_name             = "http"
    protocol                       = "Http"
  }

  request_routing_rule {
    name                       = "basic-gateway-routing-rule"
    priority                   = 9
    rule_type                  = "Basic"
    http_listener_name         = "http-listener"
    backend_address_pool_name  = "backend-addresses"
    backend_http_settings_name = "http-settings"
  }
 }


#nat gateway

resource "azurerm_public_ip" "nat_gateway_ip" {
  name                = "nat-gateway-public-ip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_nat_gateway" "nat_gw" {
  name                    = "ecommerce-nat-gateway"
  location                = var.location
  resource_group_name     = var.resource_group_name
  sku_name                = "Standard"
  idle_timeout_in_minutes = 10
  tags                    = var.tags
}

# gateway binding
resource "azurerm_nat_gateway_public_ip_association" "nat_gw_ip_assoc" {
  nat_gateway_id       = azurerm_nat_gateway.nat_gw.id
  public_ip_address_id = azurerm_public_ip.nat_gateway_ip.id
}
#association
resource "azurerm_subnet_nat_gateway_association" "private_subnet_nat_assoc" {
  subnet_id      = azurerm_subnet.private-sub
  nat_gateway_id = azurerm_nat_gateway.nat_gw.id
}

output "public_ip_id" {
  value = azurerm_public_ip.public_ip.id
}

output "public_subnet_id" {
  value = azurerm_subnet.public-sub.id
}
output "private_subnet" {
  value = azurerm_subnet.private-sub.id
}
output "postgres_subnet" {
  value = azurerm_subnet.postgres-sub.id
}
output "acr_subnet" {
  value = azurerm_subnet.acr-sub.id
}
output "vnet" {
  value = azurerm_virtual_network.ecommerce-vnet.id
}
output "vnet_id" {
  # Expose the VNet ID explicitly so DNS and private endpoint modules do not pass the whole resource.
  value = azurerm_virtual_network.ecommerce-vnet.id
}
output "redis_subnet" {
  value = azurerm_subnet.redis-sub.id

}
output "payment_ip" {
  value = azurerm_public_ip.payment_ip.id
  
}