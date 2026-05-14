terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# VPC _______________________________________________________________________
resource "aws_vpc" "innovatech_vpc" {
    cidr_block              = "10.0.0.0/16"
    enable_dns_hostnames    = true
}

resource "aws_internet_gateway" "innovatech_igw" {
  vpc_id = aws_vpc.innovatech_vpc.id
}

# Red publica ---------------------------------------------------------------
resource "aws_subnet" "public" {
  vpc_id                    = aws_vpc.innovatech_vpc.id
  cidr_block                = "10.0.1.0/24"
  availability_zone         = "${var.aws_region}"
  map_public_ip_on_launch   = true
}
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.innovatech_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.innovatech_igw.id
  }
}
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Red privada ---------------------------------------------------------------
resource "aws_subnet" "private" {
  vpc_id                    = aws_vpc.innovatech_vpc.id
  cidr_block                = "10.0.2.0/24"
  availability_zone         = "${var.aws_region}a"
}
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.innovatech_vpc.id
}
resource "aws_route_table_association" "private" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}

# SECURITY GROUPS ___________________________________________________________

# ECR _______________________________________________________________________

# EC2 MYSQL _________________________________________________________________

# Cloud watch

# Aumentar el volumen 

# ECS _______________________________________________________________________
# TASK APP __________________________________________________________________

# SERVICE ___________________________________________________________________
