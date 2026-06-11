terraform {
  required_providers {
    aws = {
        source = "hashicorp/aws"
        version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

#Vamos a crear el ECR: 3 repositorios
resource "aws_ecr_repository" "backend_ventas" {
  name              = "devops-ev2-itech-backend_ventas"
  tags = { Name     = "devops-ev2-itech-backend_ventas"}  
  force_delete      = true
  
  image_scanning_configuration {
    scan_on_push    = true
  }
}
resource "aws_ecr_repository" "backend_api" {
  name              = "devops-ev2-itech-backend_api"
  tags = { Name     = "devops-ev2-itech-backend_api"}  
  force_delete      = true

  image_scanning_configuration {
    scan_on_push    = true
  }
}
resource "aws_ecr_repository" "frontend" {
  name              = "devops-ev2-itech-frontend"
  tags = { Name     = "devops-ev2-itech-frontend"}  
  force_delete      = true

  image_scanning_configuration {
    scan_on_push    = true
  }
}