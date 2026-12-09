<div align="center">

# LayerStack

**Despliegue seguro de una infraestructura web segmentada en AWS**

Proyecto Final del ciclo de Técnico Superior en Administración de Sistemas Informáticos en Red (ASIR) · UNIR FP

![Estado](https://img.shields.io/badge/estado-en%20desarrollo-orange)
![AWS](https://img.shields.io/badge/AWS-eu--west--1-232F3E)
![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04%20LTS-E95420?logo=ubuntu&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?logo=docker&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?logo=postgresql&logoColor=white)
![Nginx](https://img.shields.io/badge/Nginx-009639?logo=nginx&logoColor=white)
![Prometheus](https://img.shields.io/badge/Prometheus-E6522C?logo=prometheus&logoColor=white)
![Grafana](https://img.shields.io/badge/Grafana%20%2B%20Loki-F46800?logo=grafana&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/CI%2FCD-GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)
![Conventional Commits](https://img.shields.io/badge/Conventional%20Commits-1.0.0-FE5196?logo=conventionalcommits&logoColor=white)

[De qué trata](#de-qué-trata-el-proyecto) · [Equipo](#equipo) · [Infraestructura](#infraestructura) · [Estructura](#estructura-del-repositorio) · [Git](#cómo-trabajamos-con-git)

</div>

---

## De qué trata el proyecto

LayerStack S.L. es una empresa ficticia que ofrece a sus usuarios una aplicación web para vigilar sus tareas programadas. Dicha aplicación funciona actualmente en un servidor propio de la empresa y se quiere migrar a AWS. Nosotros hacemos el papel del equipo de sistemas de LayerStack, con lo que nuestro trabajo consiste en desplegar y mantener la aplicación en la nube teniendo en cuenta no solo que funcione, sino también que sea segura, que se pueda vigilar y que se puedan recuperar los datos si algo falla.

Como aplicación usamos Healthchecks, una aplicación de código abierto ya existente. El objetivo del proyecto no es programarla, sino administrar la infraestructura que la sostiene.

![Arquitectura de LayerStack con acceso por Session Manager](docs/arquitectura/layerstack_arquitectura_session_manager.drawio.png)

La arquitectura inicial, con acceso por un bastión, está en [docs/arquitectura/layerstack_arquitectura_bastion.drawio.png](docs/arquitectura/layerstack_arquitectura_bastion.drawio.png). Los diagramas se editan con draw.io a partir de los ficheros `.drawio` de la misma carpeta.

## Equipo

| Integrante | Parte técnica |
|---|---|
| Juan Manuel Escudier Vázquez | Cloud (AWS), redes y segmentación, usuarios y permisos, IAM y S3, scripts y CI/CD |
| Alejandro Ezkerra González | Servicios (web, base de datos y aplicación), monitorización, copias de seguridad y recuperación |
| Samuel Manzanares Hidalgo | Seguridad y hardening, logs centralizados con Loki y conexión al exterior |

## Infraestructura

Toda la infraestructura está desplegada en la región de Irlanda (eu-west-1), dentro de una única zona de disponibilidad (eu-west-1a) para ajustarnos al coste y al alcance del proyecto.

Hemos creado una VPC propia con el rango 10.0.0.0/16, dividida en una subred pública y tres privadas. En la subred pública solo se encuentra el NAT Gateway, por el que salen a Internet las máquinas privadas, mientras que el servidor web, la base de datos y el servidor de monitorización se encuentran cada uno en su propia subred privada, sin IP pública y sin acceso directo desde Internet.

Cada instancia tiene su propio Security Group, de forma que solo se permite el tráfico estrictamente necesario. Por ejemplo, a la base de datos únicamente se puede llegar desde el servidor web por el puerto 5432. Para administrar las máquinas usamos AWS Systems Manager Session Manager, con nuestro usuario y nuestra clave de siempre, con lo que ningún Security Group tiene abierto el puerto 22. Al principio usábamos un bastión, que retiramos en diciembre de 2026. Todo ello se explica con más detalle en la carpeta docs.

## Estructura del repositorio

```
.
├── app/                 Aplicación Healthchecks (código de terceros)
├── docs/
│   ├── arquitectura/          Diagramas de la infraestructura
│   ├── red.md                 VPC, subredes, Internet Gateway y tablas de rutas
│   ├── seguridad-y-acceso.md  Security Groups, acceso SSH y ajustes de las instancias
│   ├── permisos.md            Cuenta de AWS, usuarios y perfiles de mínimo privilegio
│   ├── salida-a-internet.md   Opciones de NAT para las subredes privadas
│   ├── servicios.md           Programas instalados en la web, la base de datos y la monitorización
│   ├── decisiones.md          Registro de decisiones con fecha y motivo
│   ├── guia-rapida.md         Comprobaciones básicas antes de trabajar en AWS
│   └── convenciones-git.md
├── infra/
│   ├── cloud-init/      User data con el que se lanzan las instancias EC2
│   ├── db/              compose.yml y .env.example de PostgreSQL
│   ├── ssh/             Plantillas de ~/.ssh/config (Session Manager y la antigua con bastión)
│   └── web/             compose.yml y .env.example de Healthchecks
└── README.md
```

## Sobre Healthchecks

La carpeta app contiene el código de [Healthchecks](https://github.com/healthchecks/healthchecks), que se distribuye con licencia BSD-3-Clause (se puede consultar en app/LICENSE). Este código no es nuestro, ya que lo usamos únicamente como carga de trabajo para el proyecto.

## Cómo trabajamos con Git

Para que el historial sea fácil de seguir y se pueda ver qué ha hecho cada uno, los tres seguimos las mismas normas, como pueden ser los mensajes de commit con Conventional Commits o el uso de una rama por tarea. Están explicadas en el documento de [convenciones de Git](docs/convenciones-git.md).

## Secretos

En este repositorio no se guarda ningún secreto, como pueden ser claves privadas, contraseñas, ficheros .env o el estado de Terraform. Todos ellos se guardan fuera del repositorio y el .gitignore solo actúa como una segunda barrera por si algo se nos escapa.
