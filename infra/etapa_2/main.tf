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

/*----------Data de los Repositorios----------*/
data "aws_ecr_repository" "backend_ventas_repo" {
  name = "devops-ev2-itech-backend_ventas"
}

data "aws_ecr_repository" "backend_despacho_repo" {
  name = "devops-ev2-itech-backend_api"
}

data "aws_ecr_repository" "frontend_repo" {
  name = "devops-ev2-itech-frontend"
}

/*----------Creando la VPC----------*/

resource "aws_vpc" "main_vpc" {
    cidr_block = "10.0.0.0/16"

    enable_dns_hostnames = true
    enable_dns_support = true

    tags = {
        Name = "innovatech-vpc"
    }
}
resource "aws_internet_gateway" "igw" {
    vpc_id = aws_vpc.main_vpc.id

    tags = {
        Name = "innovatech-igw"
    }
}
# Subred publica
resource "aws_subnet" "public_subnet" {
    vpc_id = aws_vpc.main_vpc.id

    cidr_block = "10.0.1.0/24"

    availability_zone = "${var.aws_region}a"
    map_public_ip_on_launch = true

    tags = {
      Name = "public-subnet"
    }
}
resource "aws_subnet" "public_subnet_2" {
    vpc_id = aws_vpc.main_vpc.id

    cidr_block = "10.0.3.0/24"

    availability_zone = "${var.aws_region}b"
    map_public_ip_on_launch = true

    tags = {
      Name = "public-subnet-2"
    }
}
# Subred privada
resource "aws_subnet" "private_subnet" {
    vpc_id = aws_vpc.main_vpc.id

    cidr_block = "10.0.2.0/24"

    availability_zone = "${var.aws_region}b"

    tags = {
        Name = "private-subnet"
    }
}
resource "aws_subnet" "private_subnet_2" {
    vpc_id = aws_vpc.main_vpc.id

    cidr_block = "10.0.4.0/24"

    availability_zone = "${var.aws_region}a"

    tags = {
        Name = "private-subnet-2"
    }
}

resource "aws_eip" "nat_eip" {
    domain = "vpc"
}
resource "aws_nat_gateway" "nat" {
    allocation_id = aws_eip.nat_eip.id

    subnet_id = aws_subnet.public_subnet.id

    tags = {
        Name = "innovatech-nat"
    }
    depends_on = [ aws_internet_gateway.igw ]
}

# Route Tables y asociaciones
resource "aws_route_table" "public_rt" {
    vpc_id = aws_vpc.main_vpc.id

    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.igw.id
    }
    tags = {
        Name = "public-rt"
    }
}
resource "aws_route_table_association" "public_asso" {
    subnet_id = aws_subnet.public_subnet.id
    route_table_id = aws_route_table.public_rt.id
}
resource "aws_route_table_association" "public_asso_2" {
    subnet_id = aws_subnet.public_subnet_2.id
    route_table_id = aws_route_table.public_rt.id
}

resource "aws_route_table" "private_rt" {
    vpc_id = aws_vpc.main_vpc.id

    route {
        cidr_block = "0.0.0.0/0"
        nat_gateway_id = aws_nat_gateway.nat.id
    }
    tags = {
        Name = "private-rt"
    }
}
resource "aws_route_table_association" "private_asso" {
    subnet_id = aws_subnet.private_subnet.id
    route_table_id = aws_route_table.private_rt.id
}
resource "aws_route_table_association" "private_asso_2" {
    subnet_id      = aws_subnet.private_subnet_2.id
    route_table_id = aws_route_table.private_rt.id
}

/*----------Creando los SG----------*/
resource "aws_security_group" "frontend_sg" {
    name = "frontend-sg"
    vpc_id = aws_vpc.main_vpc.id

    ingress {
        from_port = 80
        to_port   = 80
        protocol  = "tcp"
        
        security_groups = [aws_security_group.frontend_alb_sg.id]
    }
    egress {
        from_port = 0
        to_port   = 0
        protocol  = "-1"
        
        cidr_blocks = ["0.0.0.0/0"]
    }
}
resource "aws_security_group" "frontend_alb_sg" {
    name   = "frontend-alb-sg"
    vpc_id = aws_vpc.main_vpc.id

    ingress {
        from_port   = 80
        to_port     = 80
        protocol    = "tcp"

        cidr_blocks = ["0.0.0.0/0"]
    }

    egress {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"

        cidr_blocks = ["0.0.0.0/0"]
    }
}

resource "aws_security_group" "backend_despacho_sg" {
    name = "backend-despacho-sg"
    vpc_id = aws_vpc.main_vpc.id

    ingress {
        from_port = 8080
        to_port   = 8080
        protocol  = "tcp"

        security_groups = [ aws_security_group.internal_alb_sg.id ]
    }
    egress {
        from_port = 0
        to_port   = 0
        protocol  = "-1"

        cidr_blocks = ["0.0.0.0/0"]
    }
}
resource "aws_security_group" "backend_ventas_sg" {
    name = "backend-ventas-sg"
    vpc_id = aws_vpc.main_vpc.id

    ingress {
        from_port = 8080
        to_port   = 8080
        protocol  = "tcp"

        security_groups = [ aws_security_group.backend_ventas_alb_sg.id ]
    }
    egress {
        from_port = 0
        to_port   = 0
        protocol  = "-1"

        cidr_blocks = ["0.0.0.0/0"]
    }
}
resource "aws_security_group" "database_sg" {
    name = "database-sg"
    vpc_id = aws_vpc.main_vpc.id

    ingress {
        from_port = 3306
        to_port   = 3306
        protocol  = "tcp"

        security_groups = [ 
            aws_security_group.backend_ventas_sg.id,
            aws_security_group.backend_despacho_sg.id
        ]
    }
    egress {
        from_port = 0
        to_port   = 0
        protocol  = "-1"

        cidr_blocks = ["0.0.0.0/0"]
    }
}
/*----------ALB load balancer no se que----------*/
resource "aws_security_group" "internal_alb_sg" {
    name   = "internal-alb-sg"
    vpc_id = aws_vpc.main_vpc.id

    ingress {
        from_port       = 8080
        to_port         = 8080
        protocol        = "tcp"
        security_groups = [aws_security_group.frontend_sg.id]
    }

    egress {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}
resource "aws_lb" "backend_internal_alb" {
    name               = "backend-internal-alb"
    internal           = true
    load_balancer_type = "application"

    security_groups = [aws_security_group.internal_alb_sg.id]

    subnets = [
        aws_subnet.public_subnet.id,
        aws_subnet.public_subnet_2.id
    ]
}
resource "aws_lb_target_group" "backend_despacho_tg" {
    name        = "backend-despacho-tg"
    port        = 8080
    protocol    = "HTTP"
    target_type = "ip"

    vpc_id = aws_vpc.main_vpc.id

    health_check {
        path = "/health"
        port                = "traffic-port"
        healthy_threshold   = 2
        unhealthy_threshold = 5
        timeout             = 5
        interval            = 30
        matcher             = "200"
    }
}
resource "aws_lb_listener" "backend_listener" {
    load_balancer_arn = aws_lb.backend_internal_alb.arn

    port     = 8080
    protocol = "HTTP"

    default_action {
        type             = "forward"
        target_group_arn = aws_lb_target_group.backend_despacho_tg.arn
    }
}

resource "aws_security_group" "backend_ventas_alb_sg" {
    name   = "backend-ventas-alb-sg"
    vpc_id = aws_vpc.main_vpc.id

    ingress {
        from_port       = 8080
        to_port         = 8080
        protocol        = "tcp"
        security_groups = [aws_security_group.frontend_sg.id]
    }

    egress {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}
resource "aws_lb" "backend_ventas_alb" {
    name               = "backend-ventas-alb"
    internal           = true
    load_balancer_type = "application"

    security_groups = [aws_security_group.backend_ventas_alb_sg.id]

    subnets = [
        aws_subnet.public_subnet.id,
        aws_subnet.public_subnet_2.id
    ]
}
resource "aws_lb_target_group" "backend_ventas_tg" {
    name        = "backend-ventas-tg"
    port        = 8080
    protocol    = "HTTP"
    target_type = "ip"

    vpc_id = aws_vpc.main_vpc.id

    health_check {
        path = "/health"
        port                = "traffic-port"
        healthy_threshold   = 2
        unhealthy_threshold = 5
        timeout             = 5
        interval            = 30
        matcher             = "200"
    }
}
resource "aws_lb_listener" "backend_ventas_listener" {
    load_balancer_arn = aws_lb.backend_ventas_alb.arn

    port     = 8080
    protocol = "HTTP"

    default_action {
        type             = "forward"
        target_group_arn = aws_lb_target_group.backend_ventas_tg.arn
    }
}

resource "aws_lb" "frontend_alb" {
    name               = "frontend-alb"
    internal           = false
    load_balancer_type = "application"

    security_groups = [aws_security_group.frontend_alb_sg.id]

    subnets = [
        aws_subnet.public_subnet.id,
        aws_subnet.public_subnet_2.id
    ]
}
resource "aws_lb_target_group" "frontend_tg" {
    name        = "frontend-tg"
    port        = 80
    protocol    = "HTTP"
    target_type = "ip"

    vpc_id = aws_vpc.main_vpc.id

    health_check {
        path = "/"
        port = "80"
    }
}
resource "aws_lb_listener" "frontend_listener" {
    load_balancer_arn = aws_lb.frontend_alb.arn

    port     = 80
    protocol = "HTTP"

    default_action {
        type             = "forward"
        target_group_arn = aws_lb_target_group.frontend_tg.arn
    }
}

/*----------Cloud watch logs----------*/
resource "aws_cloudwatch_log_group" "ecs_logs" {
    name = "/ecs/innovatech"
    retention_in_days = 7
}
/*----------ECS Cluster----------*/
resource "aws_eks_cluster" "main_cluster" {
    name = "innovatech-cluster"
    role_arn = data.aws_iam_role.lab_role.arn
    vpc_config {
        subnet_ids = [aws_subnet.public_subnet.id,
                      aws_subnet.public_subnet_2.id]

    }
}
resource "aws_eks_node_group" "workers" {
    cluster_name = aws_eks_cluster.main_cluster.name
    node_group_name = "workers"
    node_role_arn = data.aws_iam_role.lab_role.arn
    subnet_ids = [aws_subnet.public_subnet.id,
                  aws_subnet.public_subnet_2.id]
    scaling_config {
        desired_size = 2
        max_size = 3
        min_size = 1
    }
}
/*----------IAM Role----------*/
data "aws_iam_role" "lab_role" {
    name = "LabRole"
}
/*----------MySQL EC2----------*/
resource "aws_instance" "innovatech_db" {
    ami             = data.aws_ami.amazon_linux.id
    instance_type   = "t3.micro"
    subnet_id       = aws_subnet.private_subnet.id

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
        -e MYSQL_DATABASE=innovatech_db \
        -e MYSQL_ROOT_HOST=% \
        -p 3306:3306 \
        --log-opt max-size=10m \
        --log-opt max-file=3 \
        mysql:8-oracle \
        --bind-address=0.0.0.0 \
        --performance-schema=OFF

        # Esperar a que MySQL arranque completamente
        sleep 30

        # Crear usuario para la aplicación
        docker exec mysql mysql -uroot -proot -e "
        CREATE USER IF NOT EXISTS 'innovatech_user_db'@'%' IDENTIFIED BY 's38Jshf&27!';

        GRANT ALL PRIVILEGES ON innovatech_db.* TO 'innovatech_user_db'@'%';

        FLUSH PRIVILEGES;
        "

        EOF
        
    tags = {
        Name = "${var.project_name}-mysql"
    }
}

/*----------Definicion de Tareas----------*/
resource "aws_ecs_task_definition" "frontend_task" {
    family                   = "frontend-task"
    network_mode             = "awsvpc"
    requires_compatibilities = ["FARGATE"]

    cpu    = "1024"
    memory = "2048"

    execution_role_arn = data.aws_iam_role.lab_role.arn

    container_definitions = jsonencode([
        {
            name = "frontend"
            image = "${data.aws_ecr_repository.frontend_repo.repository_url}:latest"
            essential = true

            portMappings = [{ containerPort = 80 }]

            environment = [
                {
                    name  = "BACKEND_DESPACHO_URL"
                    value = "http://${aws_lb.backend_internal_alb.dns_name}:8080"
                },{
                    name  = "BACKEND_VENTAS_URL"
                    value = "http://${aws_lb.backend_ventas_alb.dns_name}:8080"
                }
            ]

            logConfiguration = {
                logDriver = "awslogs"

                options = {
                    awslogs-group         = aws_cloudwatch_log_group.ecs_logs.name
                    awslogs-region        = var.aws_region
                    awslogs-stream-prefix = "frontend"
                }
            }
        }
    ])
}

resource "aws_ecs_task_definition" "backend_despacho_task" {
    family                   = "backend-despacho-task"
    network_mode             = "awsvpc"
    requires_compatibilities = ["FARGATE"]

    cpu    = "1024"
    memory = "2048"

    execution_role_arn = data.aws_iam_role.lab_role.arn

    container_definitions = jsonencode([
        {
            name = "backend-despacho"
            image = "${data.aws_ecr_repository.backend_despacho_repo.repository_url}:latest"
            essential = true
            
            portMappings = [{ containerPort = 8080 }]

            environment = [
                {
                    name  = "DB_HOST"
                    value = aws_instance.innovatech_db.private_ip
                },{
                    name  = "DB_NAME"
                    value = var.db_name
                },{
                    name  = "DB_USER"
                    value = var.db_user
                },{
                    name  = "DB_PASSWORD"
                    value = var.db_password
                }
            ]

            logConfiguration = {
                logDriver = "awslogs"

                options = {
                    awslogs-group         = aws_cloudwatch_log_group.ecs_logs.name
                    awslogs-region        = var.aws_region
                    awslogs-stream-prefix = "backend-despacho"
                }
            }
        }
    ])
}

resource "aws_ecs_task_definition" "backend_ventas_task" {
    family                   = "backend-ventas-task"
    network_mode             = "awsvpc"
    requires_compatibilities = ["FARGATE"]

    cpu    = "1024"
    memory = "2048"

    execution_role_arn = data.aws_iam_role.lab_role.arn

    container_definitions = jsonencode([
        {
            name = "backend-ventas"
            image = "${data.aws_ecr_repository.backend_ventas_repo.repository_url}:latest"
            essential = true
            
            portMappings = [{ containerPort = 8080 }]

            environment = [
                {
                    name  = "DB_HOST"
                    value = aws_instance.innovatech_db.private_ip
                },{
                    name  = "DB_NAME"
                    value = var.db_name
                },{
                    name  = "DB_USER"
                    value = var.db_user
                },{
                    name  = "DB_PASSWORD"
                    value = var.db_password
                }
            ]

            logConfiguration = {
                logDriver = "awslogs"

                options = {
                    awslogs-group         = aws_cloudwatch_log_group.ecs_logs.name
                    awslogs-region        = var.aws_region
                    awslogs-stream-prefix = "backend-ventas"
                }
            }
        }
    ])
}

/*----------Definicion de Servicios ECS----------*/
resource "aws_ecs_service" "frontend_service" {
    name = "frontend-service"
    cluster = aws_ecs_cluster.main_cluster.id
    task_definition = aws_ecs_task_definition.frontend_task.arn

    launch_type = "FARGATE"

    desired_count = 1

    force_new_deployment = true

    deployment_minimum_healthy_percent = 0
    deployment_maximum_percent = 100

    depends_on = [aws_lb_listener.frontend_listener]

    load_balancer {
        target_group_arn = aws_lb_target_group.frontend_tg.arn
        container_name   = "frontend"
        container_port   = 80
    }

    network_configuration {
        subnets = [aws_subnet.public_subnet.id]
        security_groups = [aws_security_group.frontend_sg.id]
        assign_public_ip = true
    }
}

resource "aws_ecs_service" "backend_despacho_service" {
    name = "backend-despacho-service"
    cluster = aws_ecs_cluster.main_cluster.id
    task_definition = aws_ecs_task_definition.backend_despacho_task.arn

    launch_type = "FARGATE"

    desired_count = 1

    force_new_deployment = true
    health_check_grace_period_seconds = 120

    deployment_minimum_healthy_percent = 0
    deployment_maximum_percent = 100
    
    depends_on = [aws_lb_listener.backend_listener]

    load_balancer {
        target_group_arn = aws_lb_target_group.backend_despacho_tg.arn
        container_name   = "backend-despacho"
        container_port   = 8080
    }

    network_configuration {
        subnets = [
            aws_subnet.private_subnet.id,
            aws_subnet.private_subnet_2.id
        ]
        security_groups = [aws_security_group.backend_despacho_sg.id]
        assign_public_ip = false
    }
}

resource "aws_ecs_service" "backend_ventas_service" {
    name = "backend-ventas-service"
    cluster = aws_ecs_cluster.main_cluster.id
    task_definition = aws_ecs_task_definition.backend_ventas_task.arn

    launch_type = "FARGATE"

    desired_count = 1

    force_new_deployment = false
    health_check_grace_period_seconds = 120

    deployment_minimum_healthy_percent = 0
    deployment_maximum_percent = 100

    depends_on = [aws_lb_listener.backend_ventas_listener]

    load_balancer {
        target_group_arn = aws_lb_target_group.backend_ventas_tg.arn
        container_name   = "backend-ventas"
        container_port   = 8080
    }

    network_configuration {
        subnets = [
            aws_subnet.private_subnet.id,
            aws_subnet.private_subnet_2.id
        ]
        security_groups = [aws_security_group.backend_ventas_sg.id]
        assign_public_ip = false
    }
}