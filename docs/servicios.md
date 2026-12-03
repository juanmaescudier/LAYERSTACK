# Servicios

En este documento se recoge lo que hay instalado en el servidor web, la base de datos y el servidor de monitorización: qué programa, qué versión y de dónde sale. Se irá ampliando cuando se configure cada servicio.

## Cómo se ha instalado

Todo se instaló el 27/11/2026 en una sola sesión, mientras las subredes privadas tenían salida a Internet a través del NAT Gateway (ver [salida a Internet](salida-a-internet.md)). De esta forma, una vez descargado todo, el NAT se puede quitar para que no siga cobrándose. La configuración se hace después y no necesita salir a Internet.

Antes de instalar nada se actualizaron los paquetes de todas las máquinas con `sudo apt update` y `sudo apt upgrade`. En ninguna hizo falta reiniciar.

Los criterios que hemos seguido son los siguientes:

- Siempre que el programa está en los paquetes de Ubuntu, se instala desde ahí, ya que así se actualiza con `apt upgrade` junto con los parches de seguridad del sistema.
- Docker solo se usa para PostgreSQL y Healthchecks (D04, D55). El resto de servicios se instalan directamente en el sistema.
- Las imágenes de Docker se descargan con una etiqueta de versión fija y nunca con `latest`, para que al rehacer una máquina se instale exactamente lo mismo.
- Ningún usuario está en el grupo `docker`, ya que equivale a ser root. Para usar Docker siempre se escribe `sudo docker`, con lo que queda registrado en el log de sudo.

## Servidor web (10.0.2.29)

| Programa | Versión | Origen | Estado |
|---|---|---|---|
| Docker Engine | 29.1.3 | Paquete `docker.io` de Ubuntu | En marcha |
| Docker Compose | 2.40.3 | Paquete `docker-compose-v2` de Ubuntu | - |
| Healthchecks | 5.0.3 | Imagen oficial `healthchecks/healthchecks:v5.0.3` de Docker Hub (D56) | Descargada, sin arrancar |
| Nginx | 1.24.0 | Paquete `nginx` de Ubuntu | En marcha, con la página por defecto |
| node_exporter | 1.7.0 | Paquete `prometheus-node-exporter` de Ubuntu | En marcha |

## Base de datos (10.0.3.233)

| Programa | Versión | Origen | Estado |
|---|---|---|---|
| Docker Engine | 29.1.3 | Paquete `docker.io` de Ubuntu | En marcha |
| Docker Compose | 2.40.3 | Paquete `docker-compose-v2` de Ubuntu | - |
| PostgreSQL | 16 | Imagen oficial `postgres:16` de Docker Hub (D57) | Descargada, sin arrancar |
| node_exporter | 1.7.0 | Paquete `prometheus-node-exporter` de Ubuntu | En marcha |
| postgres_exporter | 0.15.0 | Paquete `prometheus-postgres-exporter` de Ubuntu (D58) | Parado y desactivado hasta configurarlo |
| AWS CLI | 2.35.21 | Snap `aws-cli` (D59) | Instalado, sin claves |

postgres_exporter se deja parado (`sudo systemctl disable --now prometheus-postgres-exporter`) porque, mientras PostgreSQL no esté en marcha, no tiene a qué conectarse y solo llenaría su registro de errores.

## Servidor de monitorización (10.0.4.118)

| Programa | Versión | Origen | Estado |
|---|---|---|---|
| node_exporter | 1.7.0 | Paquete `prometheus-node-exporter` de Ubuntu | En marcha |
| Prometheus | 2.45.3 | Paquete `prometheus` de Ubuntu | En marcha |
| Grafana | 13.3.2 | Repositorio oficial `apt.grafana.com` (D58) | En marcha |

Grafana se instaló siguiendo su documentación oficial: se descarga su clave en `/etc/apt/keyrings/grafana.asc` con permisos 644, se añade su repositorio en `/etc/apt/sources.list.d/grafana.list` y se instala con `apt`. Después hay que arrancarlo con `sudo systemctl enable --now grafana-server`, ya que no arranca solo.

## Pendiente

- Al instalarse, Nginx (80), node_exporter (9100), Prometheus (9090) y Grafana (3000) escuchan en todas las direcciones de su máquina. Los Security Groups no dejan llegar a esos puertos, pero al configurarlos se limitarán: Prometheus y Grafana solo en 127.0.0.1 (se llega por túnel SSH) y node_exporter solo en la IP privada.
- Configurar y arrancar PostgreSQL y Healthchecks. En el `docker-compose.yml` de Healthchecks hay que quitar el servicio `db`, ya que la base de datos está en otra máquina (`DB_HOST=10.0.3.233`), y publicar el puerto solo en local (`127.0.0.1:8000:8000`), ya que Docker se salta el cortafuegos de la máquina.

## Incidencias

- Disco del servidor de monitorización: D40 indica 20 GiB, pero la instancia se lanzó con el valor por defecto de 8 GiB, y después de instalar `df -h /` mostraba 6,8 GB con un 75 % ocupado. El 03/12/2026 se amplió el volumen a 20 GiB desde la consola (Modificar volumen) con la máquina parada. Al arrancar, cloud-init agrandó la partición y el sistema de archivos sin hacer nada más, y `df -h /` muestra 19 GB con un 26 % ocupado. Con la máquina encendida habría que hacerlo a mano con `growpart` y `resize2fs`.
## Fuentes

- Healthchecks, `app/docker/README.md`, apartado "Pre-built Images": https://github.com/healthchecks/healthchecks/tree/master/docker
- Grafana Labs, "Install Grafana on Debian or Ubuntu": https://grafana.com/docs/grafana/latest/setup-grafana/installation/debian/
- Amazon Web Services, "Install or update to the latest version of the AWS CLI": https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
