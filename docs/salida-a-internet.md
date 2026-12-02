# Salida a Internet de las subredes privadas

Las máquinas privadas no tienen que poder recibir conexiones desde Internet, pero sí necesitan salir a él para tareas como pueden ser actualizar el sistema, descargar imágenes de Docker o conectarse con servicios de AWS como S3 o Systems Manager. Para ello hace falta un NAT, que recibe la petición de la máquina privada, la envía a Internet con su propia IP pública y le devuelve la respuesta, sin que nadie de fuera pueda iniciar una conexión hacia dentro.

Hay que diferenciar el NAT del bastión, ya que hacen justo lo contrario. El bastión sirve para que nosotros entremos a las máquinas, mientras que el NAT sirve para que las máquinas salgan a Internet. Ambos se colocan en la subred pública, ya que necesitan llegar al Internet Gateway.

## Opciones

| Opción | Ventajas | Inconvenientes |
|---|---|---|
| NAT Gateway | Lo gestiona AWS y es lo habitual en producción | Se cobra por cada hora que existe, aunque no se use, y no se puede parar |
| Instancia NAT | Mucho más barata, se puede parar y es administración de sistemas pura | Hay que mantenerla y, si se cae, las privadas se quedan sin salida |
| Bastión haciendo de NAT | Una instancia menos | Mezcla dos funciones en la máquina más expuesta, con lo que la descartamos |
| Endpoints de VPC | El de S3 es gratuito y el tráfico no sale a Internet | Solo sirven para servicios de AWS |

## Coste

Según los precios consultados en noviembre de 2026, un NAT Gateway en Irlanda cuesta unos 0,048 $ por hora, más el tráfico que pasa por él y la IP pública. Encendido todo el día serían unos 39 $ al mes, con lo que en seis meses se comería todo el crédito del plan gratuito. Estos precios hay que comprobarlos en la calculadora de AWS antes de tomar la decisión.

## Decisión

Se ha optado por un NAT Gateway (layerstack-natgw) en modo zonal, colocado en la subred pública y con la IP elástica layerstack-eip-natgw, ya que hace falta salida a Internet para empezar a instalar paquetes y Docker en las máquinas privadas y es la opción más rápida de montar. La ruta 0.0.0.0/0 hacia dicho NAT se ha añadido en layerstack-rt-privada, con lo que la tienen las tres subredes privadas.

La consola propone por defecto el modo regional, pero hemos elegido el zonal ya que solo usamos la zona eu-west-1a. De esta forma el NAT queda dentro de la subred pública, como se ve en el diagrama, y tiene una sola IP elástica que controlamos nosotros (D53).

Al cobrarse cada hora aunque no se use, revisamos el gasto real pasados unos días. A 2 de diciembre la cuenta llevaba gastados unos 10 $, en línea con lo estimado, y como el crédito del plan gratuito lo cubre de sobra hasta que acabe el proyecto, mantenemos el NAT Gateway hasta el final (D17). La instancia NAT queda como alternativa más barata.

Si en algún momento resultara caro, se pasaría a una instancia NAT pequeña, separada del bastión, y el cambio se registraría como una decisión nueva. En ese caso, además de borrar el NAT Gateway, habría que liberar su IP elástica, ya que no se libera sola y seguiría cobrándose. Por otro lado, queda pendiente añadir un endpoint de tipo gateway para S3, por el que irán las copias de seguridad.

## Cómo se comprobará

Desde una máquina privada, el comando `curl -I https://ubuntu.com` debe responder y `sudo apt update` debe funcionar. Además, `curl https://checkip.amazonaws.com` debe devolver la IP pública del NAT y no una propia de la máquina. Sin NAT, el acceso a S3 debe seguir funcionando a través del endpoint, mientras que el resto de Internet no.
