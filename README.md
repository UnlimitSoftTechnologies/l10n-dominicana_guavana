[![License: LGPL-3](https://img.shields.io/badge/licence-LGPL--3-blue.svg)](https://www.gnu.org/licenses/lgpl-3.0.html)

# Localización RD para Facturación Fiscal

Este repositorio consolida los módulos utilizados para poder realizar facturación en República Dominicana desde los módulos de Ventas, Contable y Punto de Ventas.

Principalmente se enfoca en la gestión de los Números de Comprobantes Fiscal (**NCF**) y facilita ciertas funcionalidades para el uso de los mismos como:
- Secuencias **Preconfiguradas** para manejo de todos los NCF
   - Facturas con Valor Fiscal (para Ventas)
   - Facturas para Consumidores Finales
   - Gubernamentales
   - Regímenes Especiales
   - Comprobante para Exportaciones
   - Notas de Débito y Crédito
   - Registro de Ingreso Único
   - Comprobantes de Compras
   - Registro de Gastos Menores
   - Pagos al Exterior

- Validación en **tiempo real** de comprobantes
	- Estructura correcta del NCF digitado
	- Validación de relación **NCF-RNC** con WebService de DGII

- Consulta de **tasas de banco** en tiempo real
	- Actualización diaria de tasa USD desde el Banco Central
	- Importador de Archivo de Tasas del Banco Central para generación de histórico

- Creación de contactos por **RNC** o **Cédula**
	- Consulta con el WebService de DGII

- Emisión de Facturas Fiscales desde el **Punto de Venta**
	- **WIP**: compatibilidad con impresoras fiscales

## Despliegue (Odoo 18 con Docker)

Los archivos están en `deploy/`: Odoo 18 (imagen oficial, incluye wkhtmltopdf) y PostgreSQL 15.

### Probar en la PC (Docker Desktop)

Desde PowerShell, en `deploy\`:

1. Copiar `.env.example` a `.env` y `odoo.conf.example` a `odoo.conf`.
2. Poner una contraseña en `POSTGRES_PASSWORD` (`.env`) y el hash de la contraseña maestra en `admin_passwd`
   (`odoo.conf`).
3. Levantar: `docker compose up -d --build`
4. Seguir el arranque: `docker compose logs -f odoo` (`Ctrl+C` deja de mostrar el registro, no detiene Odoo).
5. Abrir `http://localhost:6969` y entrar con `admin` / `admin`. Cambiar esa contraseña.
6. Poner el país de la compañía en República Dominicana **antes** de instalar nada de contabilidad.
7. En Apps, quitar el filtro "Apps" e instalar los módulos `l10n_do_*` y `dgii_reports`.

| Acción | Comando |
|---|---|
| Detener | `docker compose down` |
| Aplicar cambios de un módulo | `docker compose run --rm odoo odoo -d prod -u <modulo> --stop-after-init` y `docker compose restart odoo` |
| Empezar de cero (**borra base de datos y adjuntos**) | `docker compose down -v` |

### Servidor

Preparación del servidor, una sola vez:

1. Instalar Docker y clonar en `/opt/odoo/repo` la rama que va a desplegar ese servidor (`git clone -b RAMA`): `18.0_release` en pruebas, `18.0` en producción.
2. En `deploy/`, copiar `.env.example` a `.env` y `odoo.conf.example` a `odoo.conf`, poner las contraseñas y, en `.env`, esa rama en `DEPLOY_BRANCH`.
3. Levantar Odoo:

```bash
cd /opt/odoo/repo/deploy
docker compose up -d --build
```

En el primer arranque se crea la base de datos (`ODOO_DB` de `.env`) con los módulos base de Odoo,
sin datos de demostración. Los módulos de este repositorio se instalan después desde Apps.

4. Publicar con nginx y HTTPS: `/websocket` a `127.0.0.1:7272` y el resto a `127.0.0.1:6969`.
5. Configurar GitHub y el runner, como se explica en la siguiente sección.

### Despliegue automático con un runner en Docker

El *runner* es un contenedor que espera los trabajos de GitHub y ejecuta `deploy.sh`. No hacen falta llaves SSH ni
secrets en GitHub, ni puertos abiertos.

> **El repositorio es público y el runner controla el Docker del equipo, es decir, el equipo.** Solo debe ejecutar
> código propio: no aprobar workflows de externos sin leer los cambios de `.github/` y activar 2FA en las cuentas.

#### 1. En GitHub (una vez por repositorio)

1. **Settings → Actions → General**:
   - marcar *Require approval for all external contributors*;
   - en *Workflow permissions*, marcar *Read repository contents* y dejar **sin marcar** *Allow GitHub Actions to create
     and approve pull requests*.
2. **Settings → Environments → New environment**: crear `testing` y `production`. En cada uno, en *Deployment branches
   and tags*, permitir solo su rama (`18.0_release` y `18.0`).
3. **Settings → Rules → Rulesets**, una regla `Active`, sin *bypass*, para `18.0`, `18.0_release`, `18.0_develop` y
   `18.0_hotfix`, con *Restrict deletions*, *Block force pushes* y *Require a pull request before merging*
   (1 aprobación, *Dismiss stale pull request approvals* y *Require approval of the most recent reviewable push*).
   En un repositorio privado las reglas requieren el plan Team o superior.

#### 2. Preparar los clones

En el servidor Ubuntu, o en una PC con Windows **dentro de WSL2** (con *Settings → Resources → WSL integration*
activado en Docker Desktop). No sirven los clones de `C:\`.

```bash
sudo mkdir -p /opt/odoo && sudo chown "$USER" /opt/odoo
git clone -b RAMA https://github.com/ORGANIZACION/REPOSITORIO.git /opt/odoo/repo
cd /opt/odoo/repo/deploy
cp .env.example .env
cp odoo.conf.example odoo.conf
nano .env        # contraseñas y DEPLOY_BRANCH
nano odoo.conf
docker compose up -d --build
```

En una PC que ya tiene este proyecto en Docker, agregar en ese `.env` la línea `COMPOSE_PROJECT_NAME=prueba`, para no
usar la misma base de datos, y detener antes el otro con `docker compose down` (sin `-v`): usan los mismos puertos.

Un repositorio **privado** adicional necesita una llave dentro de `/opt/odoo`, donde la ven el equipo y el runner:

```bash
mkdir -p /opt/odoo/.ssh && chmod 700 /opt/odoo/.ssh
ssh-keygen -t ed25519 -f /opt/odoo/.ssh/mi_repo_deploy -N ""
cat /opt/odoo/.ssh/mi_repo_deploy.pub   # GitHub: mi_repo → Settings → Deploy keys, sin *Allow write access*
SSH="ssh -i /opt/odoo/.ssh/mi_repo_deploy -o IdentitiesOnly=yes -o UserKnownHostsFile=/opt/odoo/.ssh/known_hosts -o StrictHostKeyChecking=accept-new"
git -c core.sshCommand="$SSH" clone -b RAMA git@github.com:ORGANIZACION/mi_repo.git /opt/odoo/mi_repo
git -C /opt/odoo/mi_repo config core.sshCommand "$SSH"
```

Después, configurarlo como indica *Agregar otros repositorios de addons* (`compose.override.yml`, `odoo.conf` y
`EXTRA_REPOS`).

#### 3. Levantar el runner

1. En GitHub: **Settings → Actions → Runners → New self-hosted runner → Linux**. Copiar solo el valor que sigue a
   `--token` (vence en una hora). No hay que ejecutar los demás comandos de esa página.
2. Obtener el usuario y el grupo de Docker:

   ```bash
   id -u
   docker run --rm -v /var/run/docker.sock:/var/run/docker.sock ghcr.io/actions/actions-runner:latest stat -c %g /var/run/docker.sock
   ```

3. Configurar y levantar:

   ```bash
   cd /opt/odoo/repo/deploy/runner
   cp .env.example .env
   nano .env   # RUNNER_URL, RUNNER_TOKEN, RUNNER_LABEL, RUNNER_UID (primer número) y DOCKER_GID (segundo)
   docker compose up -d --build
   docker compose logs -f     # debe terminar en "Listening for Jobs"
   ```

4. En **Settings → Actions → Runners** debe aparecer `Idle`.

Otro repositorio necesita su propio runner (salvo que se use uno de la organización): copiar `.env` a `mi_repo.env`,
cambiar `RUNNER_URL` y `RUNNER_TOKEN`, y ejecutar `docker compose -p runner-mi_repo --env-file mi_repo.env up -d`.
Ese repositorio necesita además una copia de `.github/workflows/deploy.yml`.

Para detenerlo: `docker compose down`. En una PC de pruebas, mantenerlo apagado cuando no se use. Para registrarlo de
nuevo: `docker compose down -v`, un token nuevo en `.env` y `docker compose up -d`.

#### 4. Desplegar

Fusionar un pull request en `18.0_release` (pruebas) o `18.0` (producción). El resultado se ve en la pestaña
**Actions**. Si los clones no están en `/opt/odoo/repo`, crear en GitHub la variable `DEPLOY_SCRIPT` (**Settings →
Secrets and variables → Actions → Variables**) con la ruta completa de `deploy.sh`.

Cuando la rama de `DEPLOY_BRANCH` tiene commits nuevos, `deploy/deploy.sh` respalda la base de datos y los archivos adjuntos
(filestore), descarga el código, actualiza los módulos (`-u`) y reinicia Odoo. Sin commits nuevos no toca nada. El
resultado se ve en la pestaña **Actions** de GitHub.

Si la actualización o el arranque fallan, el script restaura el código, la imagen, la base de datos y el filestore
anteriores, y no reintenta esos commits: el siguiente push se despliega normalmente (para reintentar los mismos,
borrar `deploy/.failed`). Si la restauración también falla, se detiene hasta restaurar a mano desde
`deploy/backups/` y borrar `deploy/.broken`. Se conservan los últimos 5 respaldos, en el mismo servidor: conviene
copiarlos además a otro sitio.

### Agregar otros repositorios de addons (opcional)

Se repite por cada repositorio. En los ejemplos se llama `mi_repo`; sus módulos deben estar en la raíz y tener las
ramas que se despliegan. Debe quedar junto a este repositorio (carpeta hermana). Nada de lo que se configura aquí se versiona en
este repositorio.

#### Archivos a configurar en `deploy/` (Windows y Ubuntu)

Docker sabe de dónde tomar cada repositorio por `compose.override.yml`. En `../../mi_repo:/mnt/mi_repo:ro`, la parte
antes de los dos puntos es la carpeta del clon vista desde `deploy/`; la segunda, la ruta dentro del contenedor, que
es la que va en `addons_path`; `ro` es solo lectura. `docker compose` lee este archivo automáticamente.

- `compose.override.yml`: una línea por repositorio.

  ```yaml
  services:
    odoo:
      volumes:
        - ../../mi_repo:/mnt/mi_repo:ro
  ```

- `odoo.conf`: agregar la ruta a `addons_path`.

  ```ini
  addons_path = /mnt/extra-addons,/mnt/mi_repo
  ```

- `.env`: la ruta del clon, para que `deploy.sh` lo actualice y revierta (solo hace falta en el servidor). Con
  varios, separados por espacios y **entre comillas**.

  ```bash
  EXTRA_REPOS="../../mi_repo ../../otro_repo"
  ```

- `extra-requirements.txt`: sus dependencias de Python, si tiene. Es un solo archivo para todos los repositorios.

#### Windows (PC, PowerShell)

Requiere Git y Docker Desktop abierto. No hace falta deploy key: se clona con el acceso propio a GitHub.

1. Clonar **el repositorio nuevo** (`mi_repo`, no este) junto a este. Si ya está clonado ahí, saltar este paso.

   ```powershell
   cd C:\ruta\custom_addons
   git clone -b RAMA git@github.com:ORGANIZACION/mi_repo.git
   ```

2. Editar los archivos:

   ```powershell
   cd l10n_do_accountant\deploy
   notepad compose.override.yml
   notepad odoo.conf
   notepad extra-requirements.txt   # solo si tiene dependencias
   ```

3. Aplicar y revisar el arranque:

   ```powershell
   docker compose up -d --build
   docker compose logs --tail 50 odoo
   ```

4. En `http://localhost:6969`, activar el modo desarrollador, usar **Apps → Update Apps List** e instalar los módulos.

`deploy.sh` es para el servidor: no ejecutarlo en Windows.

#### Ubuntu (servidor)

Requiere Git y Docker. Clonar el repositorio en `/opt/odoo/mi_repo`: si es público, por HTTPS; si es privado, con la
llave del paso *Preparar los clones*. Los pasos siguientes se ejecutan en el servidor.

1. Editar los archivos, incluido `.env`:

   ```bash
   cd /opt/odoo/repo/deploy
   nano compose.override.yml
   nano odoo.conf
   nano .env
   nano extra-requirements.txt   # solo si tiene dependencias
   ```

2. Aplicar y revisar el arranque:

   ```bash
   docker compose up -d --build
   docker compose logs --tail 50 odoo
   ```

3. En Odoo, activar el modo desarrollador, usar **Apps → Update Apps List** e instalar los módulos.

4. Para que un push a `mi_repo` también despliegue, copiar en él el workflow y levantar su runner (*Levantar el
   runner*).

## Contribuciones

Antes de hacer una contribución al repositorio a través de un PR, les recomendamos pasar por el [historial de commits de Odoo](https://github.com/odoo/odoo/commits/11.0) donde podrán visualizar el esquema el cual seguirá este repositorio.

También, antes de cualquier publicación deben leer la [guía de Contribución de OCA](https://github.com/OCA/odoo-community.org/blob/master/website/Contribution/CONTRIBUTING.rst) que es la base de nuestras políticas de contribución.

> Antes de poder hacer una contribución, si es la primera que realizas, debes crear un **issue** explicando el problema e indicando que harás un **PR**.
