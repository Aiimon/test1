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
resource "aws_security_group" "frontend_sg" {
  name = "frontend_sg"
  description = "Permite coneccion HTTP desde internet"
  vpc_id = module.vpc.vpc_id

  ingress {
    #el puerto 80 es el HTTP
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [ "0.0.0.0/0" ]
  }

  ingress {
    #el puerto 22 es el SSH
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [ "0.0.0.0/0" ]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [ "0.0.0.0/0" ]
  }
}

#---------------------------------------------------------------------------------------------
resource "aws_security_group" "backend_sg" {
  name = "backend_sg"
  description = "Permite coneccion a traves del frontend"
  vpc_id = module.vpc.vpc_id

  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    security_groups = [ aws_security_group.frontend_sg.id ]
  }

  ingress {
    #el puerto 22 es el SSH
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    security_groups = [ aws_security_group.frontend_sg.id ]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [ "0.0.0.0/0" ]
  }
}

#---------------------------------------------------------------------------------------------
resource "aws_security_group" "database_sg" {
  name = "database_sg"
  description = "Permite coneccion desde el backend"
  vpc_id = module.vpc.vpc_id

  ingress {
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    security_groups = [ aws_security_group.backend_sg.id ]
  }

  ingress {
    #el puerto 22 es el SSH
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    security_groups = [ aws_security_group.backend_sg.id ]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [ "0.0.0.0/0" ]
  }
}

# ECR _(creado en etapa 1)___________________________________________________

# EC2 MYSQL _________________________________________________________________
data "aws_ami" "amazon_linux"{
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "filtro_ec2_bdd"
    values = ["al2023-ami-*-x86_64"]
  }
}
resource "aws_instance" "innovatech_db" {
  ami = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"
  subnet_id = aws_subnet.private.id
  vpc_security_group_ids = [aws_security_group.database_sg.id]
  key_name = var.key_pair_name

  # Aumentar el volumen 
  root_block_device{
    volume_size = 20
    volume_type = "gp3"
  }
  user_data = <<-EOF
    #!/bin/bash

    yum update -y
    yum install -y docker

    systemctl start docker
    systemctl enable docker

    # Esperar a que Docker esté realmente listo
    until docker info > /dev/null 2>&1; do
      echo "Esperando Docker..."
      sleep 3
    done

    # Limpiar espacio por si acaso
    docker system prune -af

    # Levantar MySQL optimizado
    docker run -d \
    --name mysql \
    -e MYSQL_ROOT_PASSWORD=root \
    -e MYSQL_DATABASE=asistencia_db \
    -e MYSQL_ROOT_HOST=% \
    -p 3306:3306 \
    --log-opt max-size=10m \
    --log-opt max-file=3 \
    mysql:8-oracle \
    --bind-address=0.0.0.0 \
    --performance-schema=OFF
    EOF
    
    tags = {
      Name = "${var.project_name}-mysql"
    }
}

# Cloud watch
resource "aws_cloudwatch_log_group" "ecs" {
  name = "/ecs/${var.project_name}"
  retention_in_days = 7
}

# ECS _______________________________________________________________________
resource "aws_ecs_cluster" "innova_tech_cluster" {
  name = "${var.project_name}-cluster"
}
data "aws_iam_role" "lab"{
  name = "LabRole"
}

# TASK APP __________________________________________________________________
resource "aws_ecs_task_definition" "app" {
  family = "${var.project_name}-app"
  network_mode = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu = "1024"
  memory = "2048"
  execution_role_arn = data.aws_iam_role.lab.arn

  container_definitions = jsondecode([
    {
      name = "backend_venta"
      image = "${url_repositorio_ventas}:latest"

      portMappings = [{containerPort = 8080}]
      healthCheck = {
        command = ["CMD-SHELL", "curl -f http://localhost:8080/actuator/health/readiness || exit 1"]
        interval = 30
        timeout = 5
        retries = 5
        startPeriod = 120
      }
      environment= [
        {
          name = "DB_HOST",
          value = aws_instance.innovatech_db.private.ip
        },{
          name = "SPRING_DATASOURCE_URL"
          value = "jdbc:mysql://${aws_instance.innovatech_db.private_ip}:3306/innovatech_db"
        },{
          name = "SPRING_DATASOURCE_USERNAME"
          value = "root"
        },{
          name  = "SPRING_DATASOURCE_PASSWORD"
          value = "root"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs",
        options = {
          awslogs-group = aws_cloudwatch_log_group.ecs.name,
          awslogs-region = var.aws_region,
          awslogs-stream-prefix = "backend_ventas"
        }
      }
    },{
      name = "backend_api"
      image = "${url_repositorio_api}:latest"

      portMappings = [{containerPort = 8081}]
      healthCheck = {
        command = ["CMD-SHELL", "curl -f http://localhost:8080/actuator/health/readiness || exit 1"]
        interval = 30
        timeout = 5
        retries = 5
        startPeriod = 120
      }
      environment= [
        {
          name = "DB_HOST",
          value = aws_instance.innovatech_db.private.ip
        },{
          name = "SPRING_DATASOURCE_URL"
          value = "jdbc:mysql://${aws_instance.innovatech_db.private_ip}:3306/innovatech_db"
        },{
          name = "SPRING_DATASOURCE_USERNAME"
          value = "root"
        },{
          name  = "SPRING_DATASOURCE_PASSWORD"
          value = "root"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs",
        options = {
          awslogs-group = aws_cloudwatch_log_group.ecs.name,
          awslogs-region = var.aws_region,
          awslogs-stream-prefix = "backend_api"
        }
      }
    },{
      name = "frontend"
      image = "${url_repositorio_frontend}:latest"

      portMappings = [{containerPort = 80}]
      dependsOn = [
        {
          containerName = "backend_api",
          condition= "START"
        }
      ]
      logConfiguration = {
        logDriver= "awslogs",
        options = {
          awslogs-group         = aws_cloudwatch_log_group.ecs.name,
          awslogs-region        = var.aws_region,
          awslogs-stream-prefix = "frontend"
        }
      }
    }
  ])
}

# SERVICE ___________________________________________________________________
resource "aws_ecs_service" "app" {
  name = "app"
  cluster = aws_ecs_cluster.innova_tech_cluster.id
  task_definition = aws_ecs_task_definition.app.arn
  launch_type = "FARGATE"
  desired_count = 1

  force_new_deployment = true

  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent = 100

  network_configuration {
    subnets = [aws_subnet.public.id, aws_subnet.private.id]
    security_groups = [
      aws_security_group.frontend_sg.id,
      aws_security_group.backend_sg.id,
      aws_security_group.database_sg.id
    ]
    assign_public_ip = true
  }
}