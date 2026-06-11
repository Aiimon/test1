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
data "aws_ami" "amazon_linux" {
    most_recent = true
    owners      = ["amazon"]

    filter {
        name   = "name"
        values = ["al2023-ami-*-x86_64"]
    }
}
data "aws_iam_role" "labrole_it" {
  name = "LabRole"
}
//Data de los Repositorios_______________________________________________

data "aws_ecr_repository" "backend_ventas_repo" {
  name = "devops-ev2-itech-backend_ventas"
}
data "aws_ecr_repository" "backend_despacho_repo" {
  name = "devops-ev2-itech-backend_api"
}
data "aws_ecr_repository" "frontend_repo" {
  name = "devops-ev2-itech-frontend"
}

//VPC, subredes y IGW____________________________________________________

resource "aws_vpc" "main_vpc" {
    cidr_block              = "10.0.0.0/16"
    tags = { Name           = "innovatech-vpc" }
}

resource "aws_subnet" "pb_subnet_01" {
    vpc_id                  = aws_vpc.main_vpc.id
    cidr_block              = "10.0.1.0/24"
    availability_zone       = "${var.aws_region}a"
    map_public_ip_on_launch = true
    tags = { Name           = "public-subnet" }
}

resource "aws_subnet" "pb_subnet_02" {
    vpc_id                  = aws_vpc.main_vpc.id
    cidr_block              = "10.0.3.0/24"
    availability_zone       = "${var.aws_region}b"
    map_public_ip_on_launch = true
    tags = { Name           = "public-subnet-2" }
}

resource "aws_subnet" "pr_subnet_01" {
    vpc_id                  = aws_vpc.main_vpc.id
    cidr_block              = "10.0.2.0/24"
    availability_zone       = "${var.aws_region}b"
    tags = { Name           = "private-subnet" }
}

resource "aws_subnet" "pr_subnet_02" {
    vpc_id                  = aws_vpc.main_vpc.id
    cidr_block              = "10.0.4.0/24"
    availability_zone       = "${var.aws_region}a"
    tags = { Name           = "private-subnet-2" }
}

resource "aws_internet_gateway" "igw" {
    vpc_id                  = aws_vpc.main_vpc.id
    tags = { Name           = "innovatech-igw" }
}

resource "aws_route_table" "public_rt" {
    vpc_id                  = aws_vpc.main_vpc.id
    route {
        cidr_block          = "0.0.0.0/0"
        gateway_id          = aws_internet_gateway.igw.id
    }
    tags = { Name           = "public-rt" }
}

resource "aws_route_table_association" "public_asso_01" {
    subnet_id               = aws_subnet.pb_subnet_01.id
    route_table_id          = aws_route_table.public_rt.id
}

resource "aws_route_table_association" "public_asso_02" {
    subnet_id               = aws_subnet.p_subnet_02.id
    route_table_id          = aws_route_table.public_rt.id
}

resource "aws_route_table" "private_rt" {
    vpc_id                  = aws_vpc.main_vpc.id
    route {
        cidr_block          = "0.0.0.0/0"
        nat_gateway_id      = aws_nat_gateway.nat.id
    }
    tags = { Name           = "private-rt" }
}

resource "aws_route_table_association" "private_asso_01" {
    subnet_id               = aws_subnet.pr_subnet_01.id
    route_table_id          = aws_route_table.private_rt.id
}

resource "aws_route_table_association" "private_asso_02" {
    subnet_id               = aws_subnet.pr_subnet_02.id
    route_table_id          = aws_route_table.private_rt.id
}

//EKS y Node Group_______________________________________________________
resource "aws_eks_cluster" "eks_cluster" {
    name                    = "innovatech_cluster"
    role_arn                = data.aws_iam_role.labrole_it.arn
    vpc_config {
        subnet_ids = [aws_subnet.pb_subnet_01.id,
                      aws_subnet.pb_subnet_02.id]
    }
}

resource "aws_eks_node_group" "workers" {
    cluster_name            = aws_eks_cluster.eks_cluster.name
    node_group_name         = "workers"
    node_role_arn           = data.aws_iam_role.labrole_it.name
    subnet_ids = [aws_subnet.pb_subnet_01.id,
                  aws_subnet.pb_subnet_02.id]
    scaling_config {
        desired_size        = 2
        max_size            = 3
        min_size            = 1
    }
    instance_types          = ["t3.medium"]
    capacity_type           = "ON_DEMAND"
}

//DATA de los repositorios_______________________________________________
data "aws_ecr_repository" "backend_ventas_repo" {
  name = "devops-ev2-itech-backend_ventas"
}
data "aws_ecr_repository" "backend_despacho_repo" {
  name = "devops-ev2-itech-backend_api"
}
data "aws_ecr_repository" "frontend_repo" {
  name = "devops-ev2-itech-frontend"
}