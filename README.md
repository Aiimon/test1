# 🚀 Innovatech - Cloud Infrastructure & CI/CD Pipeline

¡Bienvenido al repositorio central de infraestructura y despliegue de **Innovatech**! Este proyecto automatiza por completo el ciclo de vida de la aplicación utilizando una filosofía DevOps moderna, contenedores eficientes e **Infraestructura como Código (IaC)**.

---

## 🛠️ ¿Cómo funciona este proyecto?

El funcionamiento del ecosistema Innovatech se divide en tres entornos clave y complementarios:

### 1. Entorno de Desarrollo (Local)
El equipo programa y prueba localmente usando **Docker Compose**. En este entorno, los microservicios se comunican de forma sencilla buscando el contenedor de la base de datos directamente por su nombre de servicio (`mysql`).

### 2. La Tubería de Automatización (GitHub Actions)
Al subir los cambios finales a la rama `main`, una máquina virtual en la nube se despierta de forma autónoma:
* Se conecta de forma segura a **AWS**.
* Compila el Frontend y los dos Backends en imágenes Docker de alta eficiencia.
* Sube las imágenes listas a los almacenes de **Amazon ECR**.

### 3. Entorno de Producción (AWS Cloud)
Se crean todos los recursos de AWS a través de archivos de **Terraform**, aplicando configuraciones pertinentes para permitir una conexión segura por capas:
$$\text{Frontend} \longrightarrow \text{Backends} \longrightarrow \text{Database}$$

* **Frontend y Backends:** Corren de forma Serverless en **AWS ECS Fargate** detrás de balanceadores de carga (**ALB**).
* **Base de Datos:** El motor MySQL se aloja de forma aislada en una instancia **EC2** dedicada.

---

## 🧭 Estructura del Proyecto
```
002_IHDevOps/
├── .github/
│   └── workflows/
│       ├── ci.yml             # Pipeline de Integración Continuo (Validación)
│       └── cd.yml             # Pipeline de Despliegue Continuo (Producción AWS)
├── back-ventas/               # Microservicio de Ventas (Java / Spring Boot)
│   ├── Springboot-API-REST/
│   └── Dockerfile
├── back-despachos/            # Microservicio de Despachos (Java / Spring Boot)
│   ├── Springboot-API-REST-DESPACHO/
│   └── Dockerfile
├── front_despacho/            # Interfaz de Usuario (Node.js / React)
│   └── Dockerfile
├── infra/                     # Infraestructura como Código (IaC con Terraform)
│   ├── main.tf                # Definición de recursos (VPC, ECS, ECR, Fargate, EC2)
│   ├── variables.tf           # Variables de configuración del entorno
│   ├── outputs.tf             # Datos de salida (IPs, DNS, ARNs del clúster)
│   └── terraform.tfvars       # Valores de las variables de ambiente
├── docker-compose.yml         # Orquestación para Entorno de Desarrollo Local
└── README.md
```

## 🏗️ Arquitectura de Contenedores y Componentes

La aplicación en producción se compone de 4 componentes principales distribuidos estratégicamente dentro de una **VPC**:

| Servicio | Tecnología | Entorno Cloud | Rol en la Arquitectura |
| :--- | :--- | :--- | :--- |
| **`frontend`** | Node.js / React | AWS Fargate (ECS) | Interfaz gráfica expuesta a internet a través del balanceador ALB. |
| **`back-ventas`** | Java 21 / Spring Boot | AWS Fargate (ECS) | API REST para la gestión de transacciones comerciales. |
| **`back-despachos`** | Java 21 / Spring Boot | AWS Fargate (ECS) | API REST para la logística y control de envíos. |
| **`mysql`** | MySQL 8.0 | AWS EC2 (Instancia) | Base de datos relacional aprovisionada de forma automática (User Data). |

### 🌐 Lógica de Red en AWS Fargate
A diferencia del entorno local, el entorno productivo delega la red a AWS Fargate bajo el modo **`awsvpc`**:
* **Asignación Dinámica:** Fargate aprovisiona interfaces de red virtuales (**ENI**) e IPs privadas dedicadas para cada contenedor de forma nativa. El **ALB** rastrea estas IPs automáticamente.
* **Monitoreo de Estado (Health Checks):** Los balanceadores validan continuamente que los contenedores estén sanos (`healthy`) y respondiendo correctamente.
* **Observabilidad:** Toda la actividad y salidas del sistema se centralizan a través de **AWS CloudWatch Logs** en tiempo real.

---

## 🔒 Conexión por Capas y Seguridad Cloud

Toda la infraestructura está automatizada mediante **Terraform**, lo que permite levantar un entorno idéntico, seguro y escalable en minutos. A través del código se aprovisiona:

* **Red Base (VPC):** Configuración de una VPC con **2 subredes públicas** (para los ALB) y **2 subredes privadas** (para proteger las apps y datos).
* **Enrutamiento:** Tablas de ruteo necesarias para la comunicación interna y externa de los balanceadores.
* **Application Load Balancers (ALB):** Distribuyen el tráfico hacia los servicios correspondientes garantizando alta disponibilidad.
* **Grupos de Seguridad (Security Groups):** Actúan como firewalls específicos bajo el *principio de menor privilegio* (ej. la base de datos EC2 **solo** acepta conexiones provenientes estrictamente de los contenedores backend).

---

## ⚙️ Requisitos de Ejecución e Instalación Paso a Paso

Para gestionar, previsualizar o aplicar la infraestructura desde tu computadora, debes contar con las siguientes herramientas instaladas localmente:

### 1. Instalar herramientas base
* **Docker Desktop & Docker Compose** (Para desarrollo local).
* **Terraform CLI** (Para leer archivos `.tf` y planificar cambios).
* **AWS CLI** (Interfaz de línea de comandos para autenticarse con AWS).

#### 💻 Comandos de instalación rápida:
* **Windows :**
  ```bash
  install terraform
  install awscli
  
### 2. Configuración de Credenciales de AWS
Antes de ejecutar Terraform, debes autenticar tu terminal ejecutando:
```bash
aws configure
El sistema te solicitará las credenciales de tu consola de AWS:

AWS Access Key ID

AWS Secret Access Key

💡 Nota para AWS Academy: Si usas una cuenta de AWS Academy, recuerda configurar adicionalmente el token temporal (AWS_SESSION_TOKEN) en tus variables de entorno locales.

🚀 Flujo de Trabajo (Despliegue y DevOps)
El ciclo de vida está dividido en fases secuenciales para mitigar errores en producción:

Fase Inicial: Despliegue de Infraestructura (Terraform)
📦 Etapa 1: Creación de Repositorios (ECR)
Crea los almacenes de Amazon ECR necesarios para guardar las imágenes Docker en la nube.

Bash
cd infra/etapa1  # Cambia a la carpeta de la etapa 1
terraform init   # Descarga los plugins de AWS necesarios
terraform plan   # Previsualiza de forma segura los recursos a crear
terraform apply  # Crea los almacenes ECR en AWS (escribe "yes" para confirmar)
🖥️ Etapa 2: Estructura Central, Redes y Cómputo
Una vez que el pipeline sube las imágenes iniciales a ECR, nos dirigimos a la etapa 2. Mediante bloques data se recupera la info de la etapa 1 y se despliega el resto del sistema:

Bash
cd ../etapa2     # Cambia a la carpeta de la etapa 2
terraform init   # Inicializa el entorno de trabajo para esta etapa
terraform apply  # Construye la VPC, ALBs, ECS Fargate, CloudWatch y la EC2 de MySQL
🔄 Flujo de la Aplicación y Código (CI/CD)
🧪 1. Integración Continua (CI) - Rama develop
Cada vez que se suben cambios a develop, se dispara el archivo ci.yml en GitHub Actions, el cual ejecuta:

Validación estática de la interfaz del Frontend.

Compilación y testeo del backend de Ventas (Java).

Compilación y testeo del backend de Despachos (Java).

🚀 2. Despliegue Continuo (CD) - Rama main
Al realizar un merge exitoso hacia main, el pipeline cd.yml toma el control de forma autónoma:

Autentica la máquina virtual de GitHub en AWS utilizando secretos del repositorio (AWS_ACCESS_KEY_ID, etc.).

Construye las imágenes Docker con arquitectura de producción (linux/amd64).

Sube las imágenes con el tag :latest a sus respectivos almacenes ECR.

Ejecuta un --force-new-deployment en AWS ECS Fargate, refrescando los contenedores en caliente y sin caídas de servicio.
```

🌟 Buenas Prácticas DevOps Incluidas
Docker Multi-Stage Builds: Los Dockerfiles dividen la etapa de compilación (maven:3.9-eclipse-temurin) de la de ejecución (eclipse-temurin:21-jdk), reduciendo drásticamente el tamaño de la imagen final.

Seguridad de Procesos (No-Root): Los contenedores Java no se ejecutan como root. Se crea explícitamente el usuario de sistema duocuser para mitigar vulnerabilidades de inyección de procesos.

Acceso Restringido a Base de Datos: Los contenedores backend no utilizan el usuario root de MySQL. Interactúan única y exclusivamente a través de un usuario específico con permisos limitados: innovatech_user_db.

Configuración como Código (IaC): Sin configuraciones manuales volátiles en la consola web; todo es rastreable y auditable desde el repositorio.

📈 Próximos Pasos (Cómo Extender este Proyecto)
Persistencia Cloud Avanzada: Migrar el MySQL de la instancia EC2 hacia un servicio administrado como Amazon RDS para delegar los backups y la alta disponibilidad.

Capa de Seguridad SSL/TLS: Configurar certificados HTTPS en el Application Load Balancer (ALB) para cifrar el tráfico web de extremo a extremo.

Monitoreo Centralizado y Alertas: Integrar AWS CloudWatch con alarmas SNS para notificar al equipo por correo si el consumo de CPU supera el 80% o si las APIs registran caídas.


***

### 📝 Resumen de dónde se colocaron las comillas e hilos de formato:
* **Comillas invertidas simples (\`texto\`):** Se usaron para nombres de archivos (`main.tf`, `ci.yml`), comandos cortos (`aws configure`), variables de entorno (`AWS_ACCESS_KEY_ID`), usuarios de bases de datos (`innovatech_user_db`) y nombres de servicios (`mysql`). Esto hace que resalten dentro de los párrafos.
* **Bloques de código con tres comillas invertidas (\`\`\`bash ... \`\`\`):** Se usaron para agrupar todas las secuencias de comandos de consola de manera limpia y con resaltado de sintaxis para terminales Linux/Windows.
* **Tablas de Markdown:** Se usaron para ordenar la sección de "Arquitectura de Contenedores" de modo que las tecnologías y sus roles queden legibles en una sola mirada.
