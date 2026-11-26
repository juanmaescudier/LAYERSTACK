# LayerStack

Proyecto Final del ciclo **Técnico Superior en Administración de Sistemas Informáticos en Red (ASIR)** — UNIR FP.

**LayerStack S.L.** es una empresa ficticia que ofrece una aplicación web para supervisar tareas programadas.
Nosotros somos su equipo de sistemas: migramos la aplicación a **AWS** y la desplegamos y mantenemos con una
infraestructura segmentada, con mínimo privilegio, observabilidad y copias de seguridad verificadas.

![Arquitectura de red](docs/arquitectura/layerstack_diagrama_red.png)

## Equipo

| Integrante | Responsabilidades técnicas |
|---|---|
| Juan Manuel Escudier Vázquez | Cloud (AWS), redes y segmentación, usuarios y permisos, IAM y S3, scripts, CI/CD |
| Alejandro Ezkerra González | Servicios (web, base de datos, aplicación), observabilidad, backups y recuperación |
| Samuel Manzanares Hidalgo | Seguridad y hardening, logs centralizados con Loki, exposición al exterior |

## Infraestructura (resumen)

- **Región:** `eu-west-1` (Irlanda), zona `eu-west-1a`.
- **VPC** `10.0.0.0/16` con una subred pública (bastión) y tres privadas (aplicación, datos y gestión).
- **4 instancias EC2** (Ubuntu 24.04 LTS): bastión, web, base de datos y monitorización.
- **Security Groups** por función; la base de datos solo acepta conexiones desde el servidor web.
- Acceso administrativo por **bastión + ProxyJump** (comparativa prevista con AWS Systems Manager).

## Estructura del repositorio

```
.
├── app/                 Aplicación Healthchecks (código de terceros, ver abajo)
├── docs/
│   ├── arquitectura/    Diagramas
│   └── convenciones-git.md
├── infra/
│   ├── cloud-init/      User data de las instancias EC2
│   └── ssh/             Plantilla de ~/.ssh/config (ProxyJump)
└── README.md
```

## Aplicación: Healthchecks

La carpeta `app/` contiene [Healthchecks](https://github.com/healthchecks/healthchecks), una aplicación de
código abierto (licencia BSD-3-Clause, ver `app/LICENSE`) que usamos como carga de trabajo. **No es código
nuestro**: el objeto del proyecto es la administración de la infraestructura que la sostiene.

## Convenciones

Usamos **Conventional Commits** y una rama por tarea. Ver [docs/convenciones-git.md](docs/convenciones-git.md).

## Seguridad

Ningún secreto se versiona: claves privadas, contraseñas, `.env` y estado de Terraform viven fuera del
repositorio. El `.gitignore` actúa como segunda barrera.
