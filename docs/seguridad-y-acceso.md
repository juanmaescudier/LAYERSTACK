# Seguridad y acceso a las instancias

En este documento se recogen los Security Groups de cada instancia, cómo entramos en ellas y los ajustes de seguridad con los que se han lanzado.

## Security Groups

Cada instancia tiene su propio Security Group y la regla general es que todo lo que no aparece en la tabla está prohibido. Como origen de las reglas usamos otros Security Groups en lugar de IPs sueltas, de forma que una regla como "5432 desde layerstack-sg-web" significa que se permite cualquier máquina que tenga dicho grupo, sin depender de su IP.

| Security Group | Instancia | Reglas de entrada |
|---|---|---|
| layerstack-sg-web | Servidor web | Ninguna |
| layerstack-sg-db | Base de datos | 5432/TCP desde layerstack-sg-web |
| layerstack-sg-monitor | Monitorización | 3100/TCP (Loki) desde layerstack-sg-web y layerstack-sg-db |

Desde que entramos con Session Manager no hay ninguna regla para el puerto 22. El grupo layerstack-sg-bastion se borró al retirar el bastión.

Las reglas las vamos añadiendo por fases, ya que no tiene sentido abrir puertos de servicios que todavía no existen. Por ejemplo, el 3100 de Loki se abrió cuando se montó la centralización de los registros, y el resto de puertos que hagan falta se abrirán cuando se monten sus servicios.

Por ahora la salida de todos los grupos es la que viene por defecto, es decir, se permite cualquier tráfico de salida. Restringirla sería una mejora posible, pero obliga a conocer todos los destinos a los que tienen que llegar las máquinas, como pueden ser los repositorios de Ubuntu o Docker Hub.

Al Security Group que AWS crea por defecto en la VPC le hemos quitado todas las reglas y no se usa en ninguna instancia, tal y como recomiendan los CIS Benchmarks de AWS.

## Acceso SSH

Cada uno de nosotros tiene su propio par de claves ED25519, generado en su propio ordenador. La clave privada no sale nunca de dicho ordenador y lo único que se comparte es la clave pública. De esta forma se puede saber quién ha entrado en cada máquina y, si hace falta, retirar el acceso a una sola persona sin afectar al resto.

Al lanzar una instancia, AWS solo permite elegir un par de claves, que se instala en el usuario ubuntu. Por ese motivo, las instancias se lanzan con un user data de cloud-init (infra/cloud-init) que crea un usuario de Linux para cada uno de nosotros (juanma, alex y samu), todos dentro del grupo sysadmins, con su clave pública, con sudo y sin contraseña. El usuario ubuntu queda solo como acceso de emergencia.

Desde el 9 de diciembre de 2026 entramos en las máquinas con AWS Systems Manager Session Manager y el bastión está retirado (D72). Seguimos usando SSH con nuestro usuario y nuestra clave, pero la conexión viaja dentro de una sesión de Session Manager (D87), con lo que no hace falta abrir el puerto 22 en ningún Security Group. La configuración está en infra/ssh/ssh_config.example y permite entrar con un simple `ssh layerstack-db`.

Healthchecks, Grafana y Prometheus solo escuchan en 127.0.0.1, así que para usarlos abrimos un túnel SSH por el mismo camino. Si algún día falla la clave, queda como acceso de emergencia la sesión directa desde la consola, que entra con el usuario ssm-user. Aunque ese usuario sea compartido, cada sesión queda asociada al usuario de IAM que la abrió.

Al principio usábamos un bastión con IP elástica en la subred pública y saltábamos a las privadas con ProxyJump. Lo cambiamos porque había que mantener una máquina expuesta a Internet, actualizar las reglas cada vez que cambiaba la IP de casa de alguien y pagar su instancia y su IP. La configuración antigua se guarda en infra/ssh/ssh_config.bastion.example como referencia.

## Ajustes de las instancias

| Ajuste | Valor | Motivo |
|---|---|---|
| Disco | Cifrado con la clave de AWS (aws/ebs) | Cifrado de los datos en reposo sin tener que gestionar claves |
| Metadatos | Solo IMDSv2 | Evita que un fallo en la web permita robar las credenciales del rol de la instancia |
| Protección contra terminación | Activada | Evita borrar una instancia por error al confundir Stop con Terminate |
| Créditos de CPU | Standard | En Unlimited el uso alto de CPU se cobra aparte |
