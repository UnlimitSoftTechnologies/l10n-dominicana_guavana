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

Al fusionar un pull request, un *runner* de GitHub instalado en el servidor ejecuta `deploy/deploy.sh`: respalda, actualiza y reinicia Odoo. Si
falla, restaura todo.

| Rama | Servidor | Etiqueta del runner |
|---|---|---|
| `18.0_release` | pruebas | `testing` |
| `18.0` | producción | `production` |

> El runner ejecuta código en el equipo y controla su Docker. No aprobar workflows de externos sin leerlos y usar 2FA en GitHub.

### 1. GitHub (una vez)

1. **Settings → Actions → General**: marcar *Require approval for all external contributors* y dejar sin marcar
   *Allow GitHub Actions to create and approve pull requests*.
2. **Settings → Rules → Rulesets**: proteger las ramas con pull request obligatorio y 1 aprobación, sin borrado ni
   *force push*. En repositorios privados requiere el plan Team.

### 2. Clonar (en Ubuntu, o en WSL2 si es una PC con Windows)

En Windows, activar Ubuntu en Docker Desktop (**Settings → Resources → WSL integration**) y entrar desde PowerShell
con `wsl -d Ubuntu-22.04` (`wsl -l -v` muestra el nombre; si no hay Ubuntu, `wsl --install -d Ubuntu-22.04`). Todos
los comandos siguientes van en esa terminal.

Copiar los comandos tal cual: `$USER` no se reemplaza, Linux pone ahí el usuario actual. `sudo` pide su contraseña.

```bash
sudo mkdir -p /opt/odoo && sudo chown "$USER" /opt/odoo
git clone -b 18.0_release https://github.com/ORGANIZACION/REPOSITORIO.git /opt/odoo/nombre_repo
```

En producción, usar `-b 18.0`. Este repositorio es público y no necesita llave; para clonar uno privado, ver
*Agregar otro repositorio*.

### 3. Levantar Odoo

```bash
cd /opt/odoo/nombre_repo/deploy
cp .env.example .env && cp odoo.conf.example odoo.conf
nano .env        # POSTGRES_PASSWORD y DEPLOY_BRANCH
nano odoo.conf   # admin_passwd
docker compose up -d --build
```

En `nano`: `Ctrl+O` y `Enter` guardan, `Ctrl+X` sale.

Abrir `http://localhost:6969` (`admin` / `admin`, cambiarla). Poner el país de la compañía en República Dominicana
**antes** de instalar la contabilidad y después instalar los módulos desde Apps. En un servidor, publicar con nginx y
HTTPS: `/websocket` a `127.0.0.1:7272` y el resto a `127.0.0.1:6969`.

### 4. Instalar el runner

En la terminal de Ubuntu, con un usuario que no sea `root` y pueda usar Docker (`docker ps` debe responder; en un
servidor: `sudo usermod -aG docker "$USER"` y volver a entrar).

1. En GitHub: **Settings → Actions → Runners → New self-hosted runner → Linux**.
2. Ejecutar los comandos que muestra esa página, **uno por línea**, empezando por crear la carpeta en el usuario
   (`cd ~` antes).
3. `./config.sh` hace preguntas: pulsar `Enter` en todas, excepto en las etiquetas (*labels*), donde se escribe
   `testing` (o `production`).
4. Arrancarlo:

   - PC de pruebas: `./run.sh`. Dejar la terminal abierta; `Ctrl+C` lo detiene.
   - Servidor: `sudo ./svc.sh install && sudo ./svc.sh start`, para que arranque solo.

En **Settings → Actions → Runners** debe aparecer `Idle`.

### 5. Desplegar

Antes, crear en GitHub la variable `DEPLOY_SCRIPT` (**Settings → Secrets and variables → Actions → Variables**) con el
valor `/opt/odoo/nombre_repo/deploy/deploy.sh`.

Fusionar un pull request en la rama del servidor y ver el resultado en la pestaña **Actions**.

### Agregar otro repositorio (opcional)

En los ejemplos se llama `mi_repo`.

1. Clonarlo junto al principal. Si es **privado**, necesita su propia llave:

   ```bash
   mkdir -p /opt/odoo/.ssh && chmod 700 /opt/odoo/.ssh
   ssh-keygen -t ed25519 -f /opt/odoo/.ssh/mi_repo_deploy -N ""
   cat /opt/odoo/.ssh/mi_repo_deploy.pub   # pegar en mi_repo: Settings → Deploy keys, sin "Allow write access"
   SSH="ssh -i /opt/odoo/.ssh/mi_repo_deploy -o IdentitiesOnly=yes -o UserKnownHostsFile=/opt/odoo/.ssh/known_hosts -o StrictHostKeyChecking=accept-new"
   git -c core.sshCommand="$SSH" clone -b 18.0_release git@github.com:ORGANIZACION/mi_repo.git /opt/odoo/mi_repo
   git -C /opt/odoo/mi_repo config core.sshCommand "$SSH"
   ```

2. En `/opt/odoo/nombre_repo/deploy`:
   - `compose.override.yml`:

     ```yaml
     services:
       odoo:
         volumes:
           - ../../mi_repo:/mnt/mi_repo:ro
     ```

   - `odoo.conf`: `addons_path = /mnt/extra-addons,/mnt/mi_repo`
   - `.env`: `EXTRA_REPOS="../../mi_repo"` (varios, separados por espacios)
   - `extra-requirements.txt`: dependencias de Python, si tiene.
3. `docker compose up -d --build`
4. Para que sus push desplieguen, copiarle `.github/workflows/deploy.yml` e instalar otro runner desde los ajustes de
   `mi_repo`, en otra carpeta (`~/actions-runner-mi_repo`).

### Comandos y problemas

| Situación | Qué hacer |
|---|---|
| Detener Odoo | `docker compose down` en `deploy/` |
| Detener el runner | `Ctrl+C`, o `sudo ./svc.sh stop` si es servicio |
| Borrar base de datos y adjuntos (**irreversible**) | `docker compose down -v` en `deploy/` |
| Quitar el runner | `./config.sh remove --token TOKEN` (GitHub muestra el token al pulsar *Remove*) |
| Falló un despliegue y se restauró | Subir la corrección, o borrar `deploy/.failed` para reintentar |
| Falló también la restauración | Restaurar desde `deploy/backups/` y borrar `deploy/.broken` |
| Cambió la carpeta del repositorio | Actualizar la variable `DEPLOY_SCRIPT` en GitHub |

Se guardan los últimos 5 respaldos en el mismo servidor: copiarlos también a otro sitio.

## Contribuciones

Antes de hacer una contribución al repositorio a través de un PR, les recomendamos pasar por el [historial de commits de Odoo](https://github.com/odoo/odoo/commits/11.0) donde podrán visualizar el esquema el cual seguirá este repositorio.

También, antes de cualquier publicación deben leer la [guía de Contribución de OCA](https://github.com/OCA/odoo-community.org/blob/master/website/Contribution/CONTRIBUTING.rst) que es la base de nuestras políticas de contribución.

> Antes de poder hacer una contribución, si es la primera que realizas, debes crear un **issue** explicando el problema e indicando que harás un **PR**.
