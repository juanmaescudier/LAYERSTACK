# Usuarios y permisos

## Cuenta de AWS

La cuenta de AWS es nueva y se ha creado específicamente para el proyecto. La cuenta root tiene MFA activado, no tiene claves de acceso y no se usa en el día a día, ya que solo hace falta para tareas muy concretas como pueden ser cambiar el plan de la cuenta o cerrarla.

Cada uno de nosotros tiene su propio usuario de IAM, dentro del grupo Administradores, con la política AdministratorAccess y la obligación de usar MFA. Hemos optado por usuarios de IAM en lugar de IAM Identity Center ya que este último obliga a activar AWS Organizations, algo que en el plan gratuito puede afectar a los créditos.

Que los tres tengamos permisos de administrador tiene sentido, ya que somos el equipo de sistemas y tenemos que poder crear la red, las instancias y el resto de perfiles. El mínimo privilegio lo demostramos con los perfiles ficticios de la empresa y con las cuentas de servicio.

## Perfiles ficticios de LayerStack

Para poder demostrar el principio de mínimo privilegio, hemos definido varios perfiles ficticios dentro de la empresa. Cada perfil que se cree se configurará y se comprobará, ya que un perfil que solo aparece en la documentación no demuestra nada.

| Perfil | AWS (IAM) | Servidores Linux | PostgreSQL |
|---|---|---|---|
| Sistemas | Administración con MFA | sudo en todas las máquinas | Superusuario |
| DBA | Sin acceso o solo lectura | Solo el servidor de base de datos | Administra la base de datos de la aplicación, sin ser superusuario |
| Desarrollo | Sin consola, despliegan mediante CI/CD | Solo el servidor web | Solo lectura |
| Seguridad y auditoría | Solo lectura de seguridad y registros | Lectura de logs o mediante Grafana y Loki | Sin acceso |
| Dirección | Solo facturación y costes | Sin acceso | Sin acceso |

## Cuentas de servicio

| Cuenta | Permiso | Cómo se comprueba |
|---|---|---|
| Copias de seguridad | Solo escribir en el bucket de copias, sin poder leer ni borrar | Al intentar leer o borrar debe devolver AccessDenied |
| CI/CD | Solo lo necesario para desplegar | Cualquier otra acción debe ser denegada |
| Usuario de la aplicación en PostgreSQL | Solo sus propias tablas | Al intentar acceder a otra base de datos debe ser denegado |
| Rol de las instancias | Solo lo que necesita cada máquina, como puede ser Systems Manager | Revisión de la política asociada |
