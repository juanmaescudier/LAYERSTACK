# Convenciones de Git

En este documento recogemos las normas que seguimos los tres a la hora de trabajar con Git, ya que si cada uno escribe los commits a su manera el historial acaba siendo imposible de seguir. Además, dicho historial nos sirve como prueba del trabajo que ha hecho cada uno en el proyecto.

## Mensajes de commit

Usamos Conventional Commits, con el siguiente formato:

```
<tipo>(<ámbito>): <descripción>
```

El ámbito es opcional y sirve para indicar a qué parte del proyecto afecta el cambio. Algunos ejemplos de cómo quedarían en nuestro proyecto:

```
feat(infra): añade user data de cloud-init para las instancias
fix(nginx): corrige el proxy_pass hacia gunicorn
docs(red): documenta la tabla de rutas privada
chore: actualiza el .gitignore
```

Los tipos que usamos son los siguientes:

| Tipo | Cuándo se usa |
|---|---|
| feat | Cuando se añade algo nuevo que funciona, como puede ser un servicio, un script o una configuración |
| fix | Cuando se corrige algo que estaba mal |
| docs | Cuando solo se cambia documentación (README, guías, diagramas, etc.) |
| chore | Para tareas de mantenimiento que no cambian el funcionamiento, como el .gitignore |
| refactor | Cuando se reorganiza algo sin cambiar lo que hace |
| ci | Para cambios en el pipeline de CI/CD con GitHub Actions |
| test | Para pruebas y comprobaciones |

Como ámbitos solemos usar infra, red, iam, ssh, nginx, app, db, backup, monitor, loki, hardening o ci.

A la hora de escribir la descripción hay que tener en cuenta varias cosas. La escribimos en español, en minúscula y sin punto final, y siempre en presente ("añade", "corrige", "elimina", etc.), nunca en pasado como "añadido" o "he añadido". También intentamos que cada commit recoja un solo cambio, ya que es preferible hacer varios commits pequeños que uno enorme con todo mezclado.

Si hace falta explicar el porqué de un cambio, se deja una línea en blanco debajo del título y se escribe una explicación más larga:

```
fix(db): limita las conexiones a la subred de la aplicación

Antes pg_hba.conf aceptaba conexiones desde cualquier dirección.
Ahora solo se aceptan desde 10.0.2.0/24.
```

## Ramas

La rama main tiene que funcionar siempre, con lo que nadie trabaja directamente sobre ella. Cada tarea se hace en su propia rama, a la que llamamos con el tipo y una descripción corta, como pueden ser feat/nginx-proxy, fix/backup-cron o docs/diagrama-red. Cuando la tarea está terminada se abre un Pull Request en GitHub, otro compañero lo revisa y, si está todo bien, se hace el merge a main.

## Flujo de trabajo

Estos son los comandos que usamos en el día a día:

```bash
git switch main
git pull                          # siempre lo primero
git switch -c feat/mi-tarea       # rama nueva para la tarea
# ... trabajar ...
git status                        # comprobar que no se cuela ningún secreto
git add <ficheros>
git commit -m "feat(ambito): descripcion"
git push -u origin feat/mi-tarea  # después se abre el Pull Request en GitHub
```

## Secretos

Nunca se suben al repositorio claves privadas, contraseñas, ficheros .env ni claves de acceso de AWS. El .gitignore nos sirve como segunda barrera, pero los secretos tienen que estar siempre fuera de la carpeta del repositorio.

Si por error se sube algún secreto, no basta con borrarlo en un commit nuevo, ya que sigue estando en el historial. Lo primero es avisar al grupo y cambiar dicha credencial (por ejemplo, desactivar la clave en IAM y crear una nueva).

Más información sobre Conventional Commits en https://www.conventionalcommits.org/es/v1.0.0/
