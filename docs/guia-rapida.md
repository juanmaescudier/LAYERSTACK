# Guía rápida

Antes de tocar nada en AWS conviene repasar estos puntos.

## Antes de crear cualquier cosa

Hay que comprobar que en la consola está seleccionada la región de Irlanda (eu-west-1), que se está usando la VPC layerstack-vpc-Ireland y que se ha entrado con el usuario de IAM propio y con MFA, nunca con root. Además, todo lo que se cree tiene que llevar sus etiquetas.

## Dónde va cada instancia

| Instancia | Subred | IP pública | Security Group |
|---|---|---|---|
| Bastión | layerstack-subnet-publica | Sí (IP elástica) | layerstack-sg-bastion |
| Web | layerstack-subnet-app | No | layerstack-sg-web |
| Base de datos | layerstack-subnet-datos | No | layerstack-sg-db |
| Monitorización | layerstack-subnet-gestion | No | layerstack-sg-monitor |

## Etiquetas

Las etiquetas distinguen entre mayúsculas y minúsculas, con lo que hay que escribirlas siempre igual.

| Etiqueta | Valores | Dónde |
|---|---|---|
| Name | layerstack-tipo-detalle, como puede ser layerstack-sg-web | Todo |
| Proyecto | LayerStack | Todo |
| Entorno | TFG | Recursos |
| Responsable | juanma, alex o samu, según quién responde del recurso | Todo |
| Funcion | bastion, web, db, monitor o nat | Instancias |
| Departamento | Sistemas, DBA, Desarrollo, Auditoria o Direccion | Usuarios de IAM |

La etiqueta Responsable indica quién se encarga del recurso según el reparto de tareas, no quién lo ha creado, ya que eso ya queda registrado en CloudTrail.

## Seguridad

Nunca se abre un puerto a 0.0.0.0/0 y nunca se comparten claves privadas, contraseñas ni ficheros .env, ni en el repositorio ni por WhatsApp. Si no se puede entrar por SSH al bastión, lo primero que hay que comprobar es si ha cambiado la IP de casa y, en ese caso, actualizar la regla correspondiente en layerstack-sg-bastion.

## Costes

Al terminar de trabajar hay que parar las instancias que se hayan usado (Stop, nunca Terminate), ya que en el plan gratuito todo lo que está encendido consume crédito. Antes de crear algo que se cobre por hora, como puede ser un NAT Gateway o un balanceador, hay que avisar al grupo.
