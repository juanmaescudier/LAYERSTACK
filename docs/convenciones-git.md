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

La rama main tiene que funcionar siempre, pero no todos los cambios necesitan el mismo control. Al principio hacíamos una rama y un Pull Request por cada cambio, y con la documentación acabábamos abriendo varios al día para cosas tan pequeñas como añadir una decisión, con lo que decidimos separarlo en dos casos:

| Tipo de cambio | Cómo se sube |
|---|---|
| Documentación: la carpeta docs/, el registro de decisiones, el README o erratas | Directamente a main, haciendo siempre git pull antes de tocar nada |
| Todo lo que se ejecuta o monta algo: cloud-init, scripts, configuración de servicios, workflows de CI/CD o la aplicación | En una rama con su Pull Request, que revisa otro compañero antes de hacer el merge |

En el segundo caso, la rama se crea por bloque de trabajo y no por cada cambio suelto, como puede ser feat/copias-s3 cuando esté terminado el script de copias completo. La llamamos con el tipo y una descripción corta, como pueden ser feat/nginx-proxy, fix/backup-cron o ci/despliegue. Tampoco usamos ramas personales que duren semanas, ya que se alejan de main y al juntarlas aparecen muchos más conflictos.

Los cambios que se ejecutan son los que de verdad tienen que pasar por otra persona, ya que un script de copias mal hecho o un workflow roto sí pueden causar problemas, mientras que una errata en la documentación no.

## Flujo de trabajo

Antes de nada, cada uno configura una sola vez que git pull use rebase:

```bash
git config --global pull.rebase true
```

Si al hacer git pull hay commits nuevos en GitHub y también commits nuestros que todavía no hemos subido, las dos historias se han separado y Git necesita saber cómo juntarlas. Con esta opción, aparta nuestros commits, trae los de GitHub y vuelve a aplicar los nuestros encima, con lo que el historial queda en una sola línea y no aparecen commits de merge innecesarios. Si en ese momento hay un conflicto, se resuelve igual que en un Pull Request, se hace git add del fichero y se termina con git rebase --continue. Si algo sale mal, git rebase --abort deja todo como estaba antes del pull.

Para un cambio de documentación:

```bash
git switch main
git pull                          # siempre lo primero, para no pisar lo de otro
# ... editar ...
git add docs/<fichero>
git commit -m "docs(ambito): descripcion"
git push
```

Para un bloque de trabajo que se ejecuta:

```bash
git switch main
git pull
git switch -c feat/mi-bloque      # rama nueva para el bloque
# ... trabajar, con varios commits si hace falta ...
git status                        # comprobar que no se cuela ningún secreto
git add <ficheros>
git commit -m "feat(ambito): descripcion"
git push -u origin feat/mi-bloque # después se abre el Pull Request en GitHub
```

Si mientras tanto alguien ha cambiado el mismo fichero en main, GitHub avisa de un conflicto en el Pull Request. Se resuelve dejando las dos versiones que correspondan y quitando las marcas <<<<<<<, ======= y >>>>>>>, y en el caso del registro de decisiones hay que comprobar además que no se repite ningún número.

## Registro de decisiones

Las decisiones nuevas se añaden siempre directamente en main, justo después de hacer git pull, y se suben en el momento, nunca dentro de una rama de trabajo. Al principio cada uno apuntaba sus decisiones dentro de su rama, y como las ramas tardan horas o días en fusionarse, mientras tanto otro compañero usaba los mismos números, con lo que nos ha pasado varias veces que dos decisiones distintas acababan con el mismo identificador. Si en una rama se toma una decisión, se apunta en main por separado y en el Pull Request solo se hace referencia a su número.

## Secretos

Nunca se suben al repositorio claves privadas, contraseñas, ficheros .env ni claves de acceso de AWS. El .gitignore nos sirve como segunda barrera, pero los secretos tienen que estar siempre fuera de la carpeta del repositorio.

Si por error se sube algún secreto, no basta con borrarlo en un commit nuevo, ya que sigue estando en el historial. Lo primero es avisar al grupo y cambiar dicha credencial (por ejemplo, desactivar la clave en IAM y crear una nueva).

Más información sobre Conventional Commits en https://www.conventionalcommits.org/es/v1.0.0/
