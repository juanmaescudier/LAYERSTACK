# Convenciones de Git — LayerStack

Para que el historial sea legible y se vea quién ha hecho qué, los tres usamos las mismas reglas.

## 1. Mensajes de commit: Conventional Commits

Formato:

```
<tipo>(<ámbito opcional>): <descripción en presente e imperativo>
```

Ejemplos de nuestro proyecto:

```
feat(infra): añade user data de cloud-init para las instancias
fix(nginx): corrige el proxy_pass hacia gunicorn
docs(red): documenta la tabla de rutas privada
chore: actualiza el .gitignore
```

### Tipos que usamos

| Tipo | Cuándo |
|---|---|
| `feat` | Algo nuevo que funciona: un servicio, un script, una configuración |
| `fix` | Corrige algo que estaba mal |
| `docs` | Solo documentación (README, guías, diagramas) |
| `chore` | Mantenimiento que no cambia el funcionamiento (`.gitignore`, ordenar carpetas) |
| `refactor` | Reorganiza algo sin cambiar lo que hace |
| `ci` | Cambios en el pipeline de CI/CD (GitHub Actions) |
| `test` | Pruebas y comprobaciones |

### Ámbitos habituales

`infra`, `red`, `iam`, `ssh`, `nginx`, `app`, `db`, `backup`, `monitor`, `loki`, `hardening`, `ci`.

### Reglas

- Descripción en **español**, en **minúscula** y **sin punto final**.
- **Presente e imperativo**: "añade", "corrige", "elimina" (no "añadido" ni "he añadido").
- **Un commit = un cambio lógico.** Mejor varios commits pequeños que uno enorme con todo.
- Si hace falta explicar el porqué, se deja una línea en blanco y se escribe un cuerpo:

```
fix(db): limita las conexiones a la subred de la aplicación

Antes pg_hba.conf aceptaba 0.0.0.0/0. Ahora solo 10.0.2.0/24 (D33).
```

## 2. Ramas

- `main` siempre funciona. **No se trabaja directamente en `main`.**
- Cada tarea, en su rama: `<tipo>/<descripcion-corta>`, por ejemplo `feat/nginx-proxy`, `fix/backup-cron`, `docs/diagrama-red`.
- Al terminar: **Pull Request** en GitHub, otro compañero lo revisa y se hace merge.

## 3. Flujo de trabajo diario

```bash
git switch main
git pull                          # siempre lo primero
git switch -c feat/mi-tarea       # rama nueva
# ... trabajar ...
git status                        # revisar que no se cuela ningún secreto
git add <ficheros>
git commit -m "feat(ambito): descripcion"
git push -u origin feat/mi-tarea  # y abrir el Pull Request en GitHub
```

## 4. Secretos

- **Nunca** se suben claves privadas, contraseñas, ficheros `.env` ni access keys.
- El `.gitignore` es una segunda barrera, no la primera: los secretos viven fuera del repo.
- Si algo se sube por error: **avisar al grupo**, **rotar** la credencial (no basta con borrarla, sigue en el historial).

Referencia: https://www.conventionalcommits.org/es/v1.0.0/
