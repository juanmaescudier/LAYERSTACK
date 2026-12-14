# Servicios

En este documento se recoge lo que hay instalado en el servidor web, la base de datos y el servidor de monitorización: qué programa, qué versión y de dónde sale. Se irá ampliando cuando se configure cada servicio.

## Cómo se ha instalado

Todo se instaló el 27/11/2026 en una sola sesión, mientras las subredes privadas tenían salida a Internet a través del NAT Gateway (ver [salida a Internet](salida-a-internet.md)). El NAT Gateway se mantiene hasta el final del proyecto (D17), así que las máquinas pueden seguir instalando actualizaciones.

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
| Healthchecks | 5.0.3 | Imagen oficial `healthchecks/healthchecks:v5.0.3` de Docker Hub (D56) | En marcha |
| Nginx | 1.24.0 | Paquete `nginx` de Ubuntu | En marcha, delante de Healthchecks (D88) |
| node_exporter | 1.7.0 | Paquete `prometheus-node-exporter` de Ubuntu | En marcha, solo en la IP privada |

## Base de datos (10.0.3.233)

| Programa | Versión | Origen | Estado |
|---|---|---|---|
| Docker Engine | 29.1.3 | Paquete `docker.io` de Ubuntu | En marcha |
| Docker Compose | 2.40.3 | Paquete `docker-compose-v2` de Ubuntu | - |
| PostgreSQL | 16.16 | Imagen oficial `postgres:16` de Docker Hub (D57) | En marcha |
| node_exporter | 1.7.0 | Paquete `prometheus-node-exporter` de Ubuntu | En marcha, solo en la IP privada |
| postgres_exporter | 0.15.0 | Paquete `prometheus-postgres-exporter` de Ubuntu (D58) | Parado y desactivado hasta configurarlo |
| AWS CLI | 2.35.21 | Snap `aws-cli` (D59) | Instalado, sin claves |

postgres_exporter se deja parado (`sudo systemctl disable --now prometheus-postgres-exporter`) porque, mientras PostgreSQL no esté en marcha, no tiene a qué conectarse y solo llenaría su registro de errores.

## Servidor de monitorización (10.0.4.118)

| Programa | Versión | Origen | Estado |
|---|---|---|---|
| node_exporter | 1.7.0 | Paquete `prometheus-node-exporter` de Ubuntu | En marcha, solo en la IP privada |
| Prometheus | 2.45.3 | Paquete `prometheus` de Ubuntu | En marcha, solo en 127.0.0.1 |
| Grafana | 13.3.2 | Repositorio oficial `apt.grafana.com` (D58) | En marcha |

Grafana se instaló siguiendo su documentación oficial: se descarga su clave en `/etc/apt/keyrings/grafana.asc` con permisos 644, se añade su repositorio en `/etc/apt/sources.list.d/grafana.list` y se instala con `apt`. Después hay que arrancarlo con `sudo systemctl enable --now grafana-server`, ya que no arranca solo.

## Configuración de PostgreSQL y Healthchecks

Los dos servicios se configuraron el 03/12/2026 con el mismo método: se parte de los archivos de ejemplo oficiales y se cambia solo lo necesario. Los archivos están en el repositorio, en `infra/db/` e `infra/web/`, y en cada máquina en `/opt/layerstack/db/` y `/opt/layerstack/web/`, con dueño root. El `.env` con las contraseñas solo existe en la máquina, con permisos 600 (D73). Como las carpetas son de root, `docker compose` se usa con `-f` y la ruta del archivo, por ejemplo `sudo docker compose -f /opt/layerstack/db/compose.yml ps`.

### PostgreSQL (base de datos)

- `infra/db/compose.yml` parte del ejemplo de la imagen oficial `postgres` de Docker Hub. Se ha quitado Adminer y la contraseña escrita en el archivo, se ha fijado la versión 16 y se ha añadido un nombre fijo (`layerstack-postgres`), `restart: unless-stopped`, el volumen `pgdata` para los datos y el puerto publicado solo en la IP privada (`10.0.3.233:5432`), ya que Docker se salta el cortafuegos de la máquina.
- El superusuario `postgres` solo se usa para administrar desde dentro del contenedor (`sudo docker exec -it layerstack-postgres psql -U postgres`). Healthchecks usa su propio rol `hc`, sin privilegios especiales y dueño solo de la base de datos `hc` (D74).
- Acceso limitado con `pg_hba.conf` (10/12/2026, D89). El que genera la imagen está dentro del volumen de datos y termina en `host all all all scram-sha-256`, es decir, cualquier IP podía intentar entrar a cualquier base de datos con cualquier usuario. Se ha copiado a `infra/db/pg_hba.conf` y se han dejado solo dos líneas: `local all all trust` (el socket, solo desde dentro del contenedor, para administrar) y `host hc hc 10.0.2.29/32 scram-sha-256` (Healthchecks, solo desde la web y solo a su base de datos). PostgreSQL usa la primera línea que encaja y, si ninguna encaja, rechaza la conexión.
- En la máquina está en `/opt/layerstack/db/pg_hba.conf` (root, 644, ya que el usuario `postgres` del contenedor tiene que poder leerlo; no contiene secretos). El compose lo monta en solo lectura en `/etc/postgresql/pg_hba.conf` y arranca PostgreSQL con `-c hba_file=/etc/postgresql/pg_hba.conf`, ya que ese parámetro solo se puede poner al arrancar. Para aplicar un cambio en el archivo hay que reiniciar el contenedor (`sudo docker compose -f /opt/layerstack/db/compose.yml restart`): al montar un solo archivo, Docker sigue viendo el antiguo si se sustituye (por ejemplo con `install`), así que no basta con recargar la configuración.
- Comprobado: `pg_hba_file_rules` muestra solo esas dos reglas, Healthchecks sigue conectado desde `10.0.2.29` y una conexión de prueba desde otra IP (un contenedor temporal en la propia máquina, que llega como `172.18.0.1`) se rechaza con `no pg_hba.conf entry` sin llegar a pedir la contraseña. Cuando se configure postgres_exporter necesitará su propia línea.

### Healthchecks (servidor web)

- `infra/web/compose.yml` e `infra/web/.env.example` parten de los de `app/docker/`. Se ha quitado el servicio `db`, se usa la imagen ya construida `healthchecks/healthchecks:v5.0.3` en lugar de `build` y el puerto se publica solo en `127.0.0.1:8000`, ya que delante irá Nginx.
- En el `.env`: `DB_HOST=10.0.3.233`, `DB_USER=hc`, `GUNICORN_WORKERS=2` (menos memoria), `REGISTRATION_OPEN=False` (nadie puede crearse una cuenta desde la web), `ALLOWED_HOSTS=localhost` y `SITE_NAME=LayerStack`.
- Al arrancar, la imagen crea sola las tablas en la base de datos (`migrate`) y cada minuto llama a `/health`, que comprueba la conexión con PostgreSQL. Si todo va bien, `docker compose ps` muestra el contenedor como `healthy`.
- Hay una cuenta de administrador, creada con `manage.py createsuperuser` (D76).
- Para administrarlo desde el navegador se abre un túnel SSH al puerto 8000 de la web (`ssh -L 8000:127.0.0.1:8000 layerstack-web`) y se entra en `http://localhost:8000`. El hardening solo permite ese túnel (D83).

### Nginx (servidor web)

Configurado el 09/12/2026 (D88). El archivo está en el repositorio en `infra/web/nginx/layerstack.conf` y en la máquina en `/etc/nginx/sites-available/layerstack`, con dueño root y permisos 644.

- Parte del sitio por defecto que trae el paquete de Ubuntu (`/etc/nginx/sites-available/default`). Se han quitado `root`, `index` y `try_files`, ya que no se sirven archivos, y todo se reenvía a Healthchecks con `proxy_pass http://127.0.0.1:8000`.
- Se pasan tres cabeceras: `Host` con el nombre que pidió el navegador (si no, Nginx manda `127.0.0.1:8000` y `ALLOWED_HOSTS` lo rechaza con un 400), `X-Forwarded-For` con la IP del cliente y `X-Forwarded-Proto` con `http` o `https`, que Healthchecks necesita para su protección CSRF.
- `X-Forwarded-For` se rellena con `$remote_addr`, que sustituye lo que mande el cliente. Healthchecks se queda con el primer valor de esa cabecera, así que con `$proxy_add_x_forwarded_for`, que añade la IP al final, un cliente podría poner delante una IP falsa.
- El sitio se activa con un enlace en `sites-enabled` y se ha quitado el enlace del `default`, que se queda en `sites-available` como referencia. Antes de aplicar cualquier cambio se comprueba con `sudo nginx -t` y se aplica con `sudo systemctl reload nginx`.
- Comprobado en la máquina: `curl -I http://localhost/` devuelve `302` hacia `/accounts/login/` con la cabecera `Server: nginx`, y `curl -I http://127.0.0.1/` devuelve `400`, porque `127.0.0.1` no está en `ALLOWED_HOSTS`.

## Configuración de la monitorización

### Prometheus y node_exporter

Configurados el 14/12/2026. Como en el resto de servicios, se parte de los archivos que trae el paquete de Ubuntu y se cambia solo lo necesario: en el repositorio hay un commit con los originales y otro con la adaptación.

- `infra/monitor/prometheus/prometheus.yml` (en la máquina, `/etc/prometheus/prometheus.yml`): el trabajo `node` lee el node_exporter de las tres máquinas por su IP privada (`10.0.2.29:9100`, `10.0.3.233:9100` y `10.0.4.118:9100`), cada uno con la etiqueta `servidor` (`web`, `bd` y `monitor`). Se han quitado `alerting` y `external_labels`: no hay Alertmanager, las alertas se hacen en Grafana (D90).
- `infra/monitor/prometheus/prometheus.default` (en la máquina, `/etc/default/prometheus`): `ARGS="--web.listen-address=127.0.0.1:9090"`, así que Prometheus solo escucha en la propia máquina (D80). Se llega por túnel SSH (`ssh -L 9090:127.0.0.1:9090 layerstack-monitor`, D83) y en Grafana su origen de datos tiene que ser `http://127.0.0.1:9090`.
- `infra/node-exporter/prometheus-node-exporter.<maquina>` (en cada máquina, `/etc/default/prometheus-node-exporter`): `ARGS="--web.listen-address=<IP privada>:9100"`. El 9100 solo está abierto desde el monitor (Security Groups y NACL).
- `infra/node-exporter/esperar-red.conf` (en cada máquina, `/etc/systemd/system/prometheus-node-exporter.service.d/esperar-red.conf`): añade `Wants=` y `After=network-online.target`. El servicio del paquete no espera a la red y, si arrancara antes de que la máquina tenga su IP, no podría escuchar en ella. Al ser un drop-in, una actualización del paquete no lo borra.
- Antes de aplicar un cambio en `prometheus.yml` se comprueba con `promtool check config /etc/prometheus/prometheus.yml`. Si cambia el archivo de `/etc/default/`, hace falta `restart` (las opciones de arranque solo se leen al arrancar); tras añadir el drop-in, `sudo systemctl daemon-reload`.
- El paquete de Ubuntu no trae la interfaz web nueva de Prometheus: `/targets` da 404. Se entra por `http://localhost:9090/`, que lleva a la interfaz clásica (Status → Targets, `/classic/targets`).
- Comprobado: `promtool` da `SUCCESS`; en Targets, `node` 3/3 y `prometheus` 1/1 en UP; `ss` muestra Prometheus en `127.0.0.1:9090` y node_exporter en la IP privada de cada máquina; tras reiniciar el monitor, los dos servicios arrancan solos y node_exporter tiene `NRestarts=0`.

### Canal de avisos de Grafana (Telegram)

Configurado el 10/12/2026 (D90). Hasta entonces Grafana no tenía ningún canal que funcionara: el que trae por defecto es de correo y no hay servidor de correo configurado, así que las alertas se marcaban en Grafana pero no avisaban a nadie.

- Se ha creado un bot de Telegram con `@BotFather` y un grupo, «LayerStack Avisos», con el bot y los tres miembros del equipo. El token del bot y el ID del grupo están en Bitwarden y en Grafana, nunca en el repositorio.
- En Grafana (Alerting → Contact points) hay un contact point de tipo Telegram, «Telegram LayerStack», con el token y el ID del grupo. Se probó con el botón «Test» y el mensaje de prueba llegó al grupo.
- Es el contact point de la política de notificación por defecto, así que cualquier alerta que no indique otra cosa llega a ese grupo.
- La salida hacia Telegram (`api.telegram.org`, HTTPS) va por el NAT Gateway (D17).

## Pendiente

- Nginx (80) y Grafana (3000) siguen escuchando en todas las direcciones de su máquina. Los Security Groups no dejan llegar a esos puertos, pero al configurarlos se limitarán: Nginx solo en 127.0.0.1 (lo pide el túnel de Cloudflare) y Grafana solo en 127.0.0.1 (se llega por túnel SSH). Prometheus y node_exporter ya están limitados (ver «Prometheus y node_exporter»).
- Configurar el correo (SMTP) de Healthchecks. Mientras tanto no puede enviar avisos por correo.
- Al publicar la web (D16), poner el dominio en `ALLOWED_HOSTS`, `SITE_ROOT` y `PING_ENDPOINT` del `.env` de la web, y en `server_name` de Nginx. Si se publica con Cloudflare Tunnel, el túnel debe apuntar a `http://localhost:80` (Nginx) y no al 8000, y habrá que revisar dos cabeceras: la IP real del cliente llega en `CF-Connecting-IP` y el HTTPS termina en Cloudflare, así que `$scheme` sería `http`.

## Incidencias

- Disco del servidor de monitorización: D40 indica 20 GiB, pero la instancia se lanzó con el valor por defecto de 8 GiB, y después de instalar `df -h /` mostraba un sistema de archivos de 6,8 GB con un 75 % ocupado (1,8 GB libres). El 03/12/2026 se amplió el volumen a 20 GiB desde la consola (Modificar volumen) con la máquina parada. Al arrancar, cloud-init agrandó la partición y el sistema de archivos sin hacer nada más, y `df -h /` muestra 19 GB con un 26 % ocupado. Con la máquina encendida habría que hacerlo a mano con `growpart` y `resize2fs`.
- Al arrancar Healthchecks, su registro mostraba `password authentication failed for user "hc"`: la contraseña del rol `hc` en PostgreSQL no era la misma que la del `.env` de la web. Se comprobó con un contenedor temporal que se conecta usando el mismo `.env`, se volvió a poner la contraseña con `\password hc` y la conexión funcionó.

## Fuentes

- Healthchecks, `app/docker/README.md`, apartado "Pre-built Images": https://github.com/healthchecks/healthchecks/tree/master/docker
- Healthchecks, "Server configuration": https://healthchecks.io/docs/self_hosted_configuration/
- Docker Hub, imagen oficial "postgres": https://hub.docker.com/_/postgres
- Docker Docs, "Define services in Docker Compose": https://docs.docker.com/reference/compose-file/services/
- Docker Docs, "Define and manage volumes in Docker Compose": https://docs.docker.com/reference/compose-file/volumes/
- Docker Docs, "Set environment variables within your container's environment": https://docs.docker.com/compose/how-tos/environment-variables/set-environment-variables/
- Docker Docs, "Port publishing and mapping": https://docs.docker.com/engine/network/port-publishing/
- Docker Docs, "Packet filtering and firewalls": https://docs.docker.com/engine/network/packet-filtering-firewalls/
- PostgreSQL 16, "CREATE ROLE", "CREATE DATABASE", "psql", "The pg_hba.conf File" y "File Locations": https://www.postgresql.org/docs/16/
- nginx, "Module ngx_http_proxy_module": https://nginx.org/en/docs/http/ngx_http_proxy_module.html
- Healthchecks, `app/docker/README.md`, apartado "TLS Termination and CSRF Protection", y `hc/api/models.py` (lectura de `X-Forwarded-For`)
- Grafana Labs, "Configure contact points" y "Configure Telegram for Alerting": https://grafana.com/docs/grafana/latest/alerting/configure-notifications/manage-contact-points/
- Grafana Labs, "Install Grafana on Debian or Ubuntu": https://grafana.com/docs/grafana/latest/setup-grafana/installation/debian/
- Amazon Web Services, "Install or update to the latest version of the AWS CLI": https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
- Prometheus, "Getting started", "Configuration", "Monitoring Linux host metrics with the Node Exporter", "prometheus" (opciones) y "promtool": https://prometheus.io/docs/
- systemd, "Running Services After the Network Is Up": https://systemd.io/NETWORK_ONLINE/
- systemd, "systemd.unit" (archivos drop-in): https://www.freedesktop.org/software/systemd/man/latest/systemd.unit.html
