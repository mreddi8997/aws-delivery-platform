data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}

locals {
  availability_zones = {
    for index, zone in slice(sort(data.aws_availability_zones.available.names), 0, 2) : tostring(index) => zone
  }
  vpc_cidr = "10.1.0.0/16"
}

resource "aws_vpc" "dr" {
  cidr_block           = local.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "petclinic-dr" }
}

resource "aws_internet_gateway" "dr" {
  vpc_id = aws_vpc.dr.id

  tags = { Name = "petclinic-dr-igw" }
}

resource "aws_subnet" "public" {
  for_each = local.availability_zones

  vpc_id            = aws_vpc.dr.id
  availability_zone = each.value
  cidr_block        = cidrsubnet(local.vpc_cidr, 8, tonumber(each.key))

  tags = { Name = "petclinic-dr-public-${each.value}" }
}

resource "aws_subnet" "app" {
  for_each = local.availability_zones

  vpc_id            = aws_vpc.dr.id
  availability_zone = each.value
  cidr_block        = cidrsubnet(local.vpc_cidr, 8, 10 + tonumber(each.key))

  tags = { Name = "petclinic-dr-app-${each.value}" }
}

resource "aws_subnet" "database" {
  for_each = local.availability_zones

  vpc_id            = aws_vpc.dr.id
  availability_zone = each.value
  cidr_block        = cidrsubnet(local.vpc_cidr, 8, 20 + tonumber(each.key))

  tags = { Name = "petclinic-dr-db-${each.value}" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.dr.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.dr.id
  }

  tags = { Name = "petclinic-dr-public" }
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_eip" "nat" {
  for_each = local.availability_zones
  domain   = "vpc"

  tags = { Name = "petclinic-dr-nat-${each.value}" }
}

resource "aws_nat_gateway" "app" {
  for_each = aws_subnet.public

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = each.value.id

  tags = { Name = "petclinic-dr-nat-${each.value.availability_zone}" }

  depends_on = [aws_route_table_association.public]
}

resource "aws_route_table" "app" {
  for_each = aws_nat_gateway.app
  vpc_id   = aws_vpc.dr.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = each.value.id
  }

  tags = { Name = "petclinic-dr-app-${local.availability_zones[each.key]}" }
}

resource "aws_route_table_association" "app" {
  for_each = aws_subnet.app

  subnet_id      = each.value.id
  route_table_id = aws_route_table.app[each.key].id
}

resource "aws_route_table" "database" {
  vpc_id = aws_vpc.dr.id

  tags = { Name = "petclinic-dr-db" }
}

resource "aws_route_table_association" "database" {
  for_each = aws_subnet.database

  subnet_id      = each.value.id
  route_table_id = aws_route_table.database.id
}
