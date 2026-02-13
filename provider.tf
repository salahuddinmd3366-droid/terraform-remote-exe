resource "azurerm_resource_group" "rg" {
    name = "abrar"
    location = "centralindia"
  
}
resource "azurerm_virtual_network" "vnet-01" {
    name = "vnet"
    address_space = ["10.0.0.0/16"]
    location = azurerm_resource_group.rg.location
    resource_group_name = azurerm_resource_group.rg.name
  
}

resource "azurerm_subnet" "subnet-1" {
    name = "subnet"
    address_prefixes = ["10.0.1.0/24"]
    virtual_network_name = azurerm_virtual_network.vnet-01.name
    resource_group_name = azurerm_resource_group.rg.name
  
}

resource "azurerm_public_ip" "pip" {
  name                = "publicip"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  allocation_method   = "Static"

  tags = {
    environment = "Production"
  }
}

resource "azurerm_network_interface" "nic" {
  name                = "networkcard"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet-1.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id = azurerm_public_ip.pip.id
  }
}

resource "azurerm_network_security_group" "nsg" {
  name                = "abrarnsg"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  security_rule {
    name                       = "test123"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "example" {
  subnet_id                 = azurerm_subnet.subnet-1.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}


resource "azurerm_linux_virtual_machine" "vm01" {

  name                = "abrar-vm"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = "Standard_B2ats_v2"
  admin_username      = "azadmin"
  disable_password_authentication = false
  admin_password      = "Password@123"

  network_interface_ids = [
    azurerm_network_interface.nic.id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }

  depends_on = [
    azurerm_public_ip.pip
  ]

  provisioner "file" {
    source      = "${path.module}/nginx.sh"
    destination = "/home/azadmin/nginx.sh"

    connection {
      type     = "ssh"
      user     = "azadmin"
      password = "Password@123"
      host     = azurerm_public_ip.pip.ip_address
    }
  }

  
  provisioner "remote-exec" {
    inline = [
      "chmod +x /home/azadmin/nginx.sh",
      "sudo /home/azadmin/nginx.sh"
    ]

    connection {
      type     = "ssh"
      user     = "azadmin"
      password = "Password@123"
      host     = azurerm_public_ip.pip.ip_address
    }
  }
}