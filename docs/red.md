# Red

En este documento se explica cómo está montada la red de LayerStack en AWS y por qué se ha hecho de esta manera.

## Región y zona de disponibilidad

Toda la infraestructura está en la región de Irlanda (eu-west-1). Elegimos dicha región ya que es la región europea más veterana de AWS, con lo que tiene disponibles todos los servicios que vamos a utilizar. Dentro de ella usamos una única zona de disponibilidad, eu-west-1a, para todas las subredes. En un entorno de producción real se repartiría todo entre varias zonas para que el servicio siguiera funcionando si cae una de ellas, pero para este proyecto nos ajustamos al coste y al alcance, algo que mencionaremos en las limitaciones del trabajo.

Hay que tener en cuenta que casi todo lo relacionado con la red es regional, es decir, una VPC creada en Irlanda no aparece si en la consola tenemos seleccionada otra región.

## VPC

La VPC es nuestra red privada dentro de AWS y se llama layerstack-vpc-Ireland, con el rango 10.0.0.0/16. No usamos la VPC que AWS crea por defecto, ya que todas sus subredes son públicas y asignan IP pública automáticamente a cualquier instancia que se lance, justo lo contrario de lo que queremos.

Los ajustes que hemos elegido al crearla han sido los siguientes:

| Ajuste | Valor | Motivo |
|---|---|---|
| Tenancy | Default | La opción Dedicated es mucho más cara y no aporta nada al proyecto |
| DHCP option set | El de por defecto | Sin él las instancias no podrían resolver nombres |
| DNS resolution | Activado | Necesario para usar el DNS de AWS dentro de la VPC |
| DNS hostnames | Activado | Lo necesitan los endpoints de tipo interface, como los de Systems Manager |
| VPC Encryption Controls | None | Tiene coste por hora y está pensado para normativas que no nos aplican |

## Subredes

Hemos dividido la VPC en cuatro subredes, todas en la zona eu-west-1a. Les hemos puesto nombre según su capa y no según la máquina que contienen, ya que en la subred pública, por ejemplo, además del bastión está también el NAT Gateway.

| Subred | Rango | Tipo | Qué contiene |
|---|---|---|---|
| layerstack-subnet-publica | 10.0.1.0/24 | Pública | Bastión y NAT Gateway |
| layerstack-subnet-app | 10.0.2.0/24 | Privada | Servidor web (Nginx y Healthchecks) |
| layerstack-subnet-datos | 10.0.3.0/24 | Privada | Base de datos (PostgreSQL en Docker) |
| layerstack-subnet-gestion | 10.0.4.0/24 | Privada | Monitorización (Prometheus, Grafana y Loki) |

Las subredes no están unas dentro de otras, sino que son cuatro trozos distintos del rango de la VPC. En cada una de ellas AWS reserva cinco direcciones (la primera, la .1 del router, la .2 del DNS, la .3 y la última), con lo que en una /24 quedan 251 direcciones utilizables.

En ninguna subred está activada la asignación automática de IP pública. Dicha IP se asigna a mano únicamente al bastión, ya que así ninguna máquina puede quedar expuesta por un despiste.

## Internet Gateway y tablas de rutas

Lo que hace que una subred sea pública o privada no es su rango de IPs, sino su tabla de rutas. El Internet Gateway (layerstack-igw) es la puerta de la VPC a Internet y está conectado a la VPC entera, pero solo pueden usarlo las subredes cuya tabla de rutas tiene una ruta hacia él.

| Tabla de rutas | Rutas | Subredes asociadas |
|---|---|---|
| layerstack-rt-publica | 10.0.0.0/16 local y 0.0.0.0/0 hacia el Internet Gateway | layerstack-subnet-publica |
| layerstack-rt-privada | 10.0.0.0/16 local y 0.0.0.0/0 hacia el NAT Gateway (layerstack-natgw) | app, datos y gestion |
| layerstack-rt-main | 10.0.0.0/16 local | Ninguna |

La ruta local la crea AWS en todas las tablas y es la que permite que las subredes se comuniquen entre sí. Lo que se permite realmente entre ellas lo deciden después los Security Groups.

Las subredes privadas siguen siendo privadas aunque tengan la ruta hacia el NAT, ya que este solo deja salir las conexiones que empiezan desde dentro y nadie desde Internet puede iniciar una conexión hacia ellas. Todo lo relacionado con dicha salida está explicado en [salida-a-internet.md](salida-a-internet.md).

La tabla principal (layerstack-rt-main) la hemos dejado solo con la ruta local y sin subredes asociadas. Cualquier subred que no tenga una tabla asociada usa la principal, con lo que si algún día se crea una subred y se nos olvida asociarla, quedará privada por defecto.

Las subredes privadas todavía no tienen salida a Internet. Las distintas opciones para dársela se explican en el documento de [salida a Internet](salida-a-internet.md).
