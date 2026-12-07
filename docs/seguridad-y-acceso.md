# Seguridad y acceso a las instancias

En este documento se recogen los Security Groups de cada instancia, cómo entramos en ellas y los ajustes de seguridad con los que se han lanzado.

## Security Groups

Cada instancia tiene su propio Security Group y la regla general es que todo lo que no aparece en la tabla está prohibido. Como origen de las reglas usamos otros Security Groups en lugar de IPs sueltas, de forma que una regla como "5432 desde layerstack-sg-web" significa que se permite cualquier máquina que tenga dicho grupo, sin depender de su IP.

| Security Group | Instancia | Reglas de entrada |
|---|---|---|
| layerstack-sg-bastion | Bastión | 22/TCP solo desde la IP de casa de cada uno de nosotros |
| layerstack-sg-web | Servidor web | 22/TCP desde layerstack-sg-bastion |
| layerstack-sg-db | Base de datos | 5432/TCP desde layerstack-sg-web y 22/TCP desde layerstack-sg-bastion |
| layerstack-sg-monitor | Monitorización | 22/TCP desde layerstack-sg-bastion |

Las reglas las vamos añadiendo por fases, ya que no tiene sentido abrir puertos de servicios que todavía no existen. Los puertos de la monitorización, el de los avisos de las tareas a Healthchecks y el de la exposición de la web al exterior se abrirán cuando se monten dichos servicios.

Por ahora la salida de todos los grupos es la que viene por defecto, es decir, se permite cualquier tráfico de salida. Restringirla sería una mejora posible, pero obliga a conocer todos los destinos a los que tienen que llegar las máquinas, como pueden ser los repositorios de Ubuntu o Docker Hub.

Al Security Group que AWS crea por defecto en la VPC le hemos quitado todas las reglas y no se usa en ninguna instancia, tal y como recomiendan los CIS Benchmarks de AWS.

## Acceso SSH

Cada uno de nosotros tiene su propio par de claves ED25519, generado en su propio ordenador. La clave privada no sale nunca de dicho ordenador y lo único que se comparte es la clave pública. De esta forma se puede saber quién ha entrado en cada máquina y, si hace falta, retirar el acceso a una sola persona sin afectar al resto.

Al lanzar una instancia, AWS solo permite elegir un par de claves, que se instala en el usuario ubuntu. Por ese motivo, las instancias se lanzan con un user data de cloud-init (infra/cloud-init) que crea un usuario de Linux para cada uno de nosotros (juanma, alex y samu), todos dentro del grupo sysadmins, con su clave pública, con sudo y sin contraseña. El usuario ubuntu queda solo como acceso de emergencia.

Para llegar a las máquinas privadas usamos el bastión con ProxyJump. El bastión solo hace de paso y la conexión con la máquina final se hace igualmente con la clave que tenemos en nuestro ordenador, con lo que en ningún momento hay que copiar una clave privada al bastión. La configuración está en infra/ssh/ssh_config.bastion.example y permite entrar con un simple `ssh layerstack-db`. Estamos pasando a AWS Systems Manager Session Manager (D72): la configuración nueva, con SSH por encima de Session Manager, está en infra/ssh/ssh_config.example.

El bastión tiene una IP elástica, ya que con la IP pública automática su dirección cambiaba cada vez que se paraba y se arrancaba la instancia y había que actualizar la configuración de los tres. Las IPs privadas no cambian al parar y arrancar las instancias.

El acceso SSH al bastión depende de la IP de casa de cada uno, que puede cambiar. Este es uno de los inconvenientes del bastión que compararemos con AWS Systems Manager, mediante el cual se puede entrar en las instancias sin tener ningún puerto abierto.

## Ajustes de las instancias

| Ajuste | Valor | Motivo |
|---|---|---|
| Disco | Cifrado con la clave de AWS (aws/ebs) | Cifrado de los datos en reposo sin tener que gestionar claves |
| Metadatos | Solo IMDSv2 | Evita que un fallo en la web permita robar las credenciales del rol de la instancia |
| Protección contra terminación | Activada | Evita borrar una instancia por error al confundir Stop con Terminate |
| Créditos de CPU | Standard | En Unlimited el uso alto de CPU se cobra aparte |
