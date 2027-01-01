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

1. Instalar Docker y clonar la rama `18.0_release` de este repositorio en `/opt/odoo/repo` (`git clone -b 18.0_release`).
2. En `deploy/`, copiar `.env.example` a `.env` y `odoo.conf.example` a `odoo.conf`, y poner las contraseñas.
3. Levantar Odoo:

```bash
cd /opt/odoo/repo/deploy
docker compose up -d --build
```

En el primer arranque se crea la base de datos (`ODOO_DB` de `.env`) con los módulos base de Odoo,
sin datos de demostración. Los módulos de este repositorio se instalan después desde Apps.

4. Publicar con nginx y HTTPS: `/websocket` a `127.0.0.1:7272` y el resto a `127.0.0.1:6969`.
5. Crear en GitHub los secrets `SSH_HOST`, `SSH_USER`, `SSH_KEY` y `SSH_KNOWN_HOSTS`.

Cada push a `18.0_release` ejecuta `deploy/deploy.sh` en el servidor: respalda la base de datos y los archivos adjuntos
(filestore), descarga el código, actualiza los módulos (`-u`) y reinicia Odoo.

Si la actualización o el arranque fallan, el script restaura el código, la imagen, la base de datos y el filestore
anteriores. Si la restauración también falla, hay que hacerla a mano desde `deploy/backups/`. Se conservan los
últimos 5 respaldos, en el mismo servidor: conviene copiarlos además a otro sitio.

### Agregar otros repositorios de addons (opcional)

Se repite por cada repositorio. En los ejemplos se llama `mi_repo`; sus módulos deben estar en la raíz y tener la
rama `18.0_release`. Debe quedar junto a este repositorio (carpeta hermana). Nada de lo que se configura aquí se versiona en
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
   git clone -b 18.0_release git@github.com:ORGANIZACION/mi_repo.git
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

Requiere Git y Docker. Un repositorio público se clona por HTTPS, sin llave. Uno privado necesita su propia deploy
key (GitHub no permite repetirla en dos repositorios).

1. Desde la PC, conectarse al servidor con el mismo usuario que hace los despliegues (el del secret `SSH_USER`),
   porque la llave queda en su carpeta `~/.ssh`. Los pasos 2 a 6 se ejecutan **en el servidor**.

   ```bash
   ssh USUARIO@IP_DEL_SERVIDOR
   ```

2. Crear la llave y mostrar la parte pública:

   ```bash
   ssh-keygen -t ed25519 -f ~/.ssh/mi_repo_deploy -N ""
   cat ~/.ssh/mi_repo_deploy.pub
   ```

3. En GitHub, en `mi_repo`: **Settings → Deploy keys → Add deploy key**, pegar esa línea y dejar sin marcar
   *Allow write access*. La llave sin `.pub` es privada: no copiarla ni subirla a ningún repositorio.

4. Clonar:

   ```bash
   printf 'Host github-mi_repo\n  HostName github.com\n  IdentityFile ~/.ssh/mi_repo_deploy\n  IdentitiesOnly yes\n' >> ~/.ssh/config
   git clone -b 18.0_release git@github-mi_repo:ORGANIZACION/mi_repo.git /opt/odoo/mi_repo
   ```

5. Editar los archivos, incluido `.env`:

   ```bash
   cd /opt/odoo/repo/deploy
   nano compose.override.yml
   nano odoo.conf
   nano .env
   nano extra-requirements.txt   # solo si tiene dependencias
   ```

6. Aplicar y revisar el arranque:

   ```bash
   docker compose up -d --build
   docker compose logs --tail 50 odoo
   ```

7. En Odoo, activar el modo desarrollador, usar **Apps → Update Apps List** e instalar los módulos.

8. Despliegue automático (opcional): copiar `.github/workflows/deploy.yml` a `mi_repo` y crear allí los secrets
   `SSH_HOST`, `SSH_USER`, `SSH_KEY` y `SSH_KNOWN_HOSTS`. Así un push a su rama `18.0_release` también despliega.

## Contribuciones

Antes de hacer una contribución al repositorio a través de un PR, les recomendamos pasar por el [historial de commits de Odoo](https://github.com/odoo/odoo/commits/11.0) donde podrán visualizar el esquema el cual seguirá este repositorio.

También, antes de cualquier publicación deben leer la [guía de Contribución de OCA](https://github.com/OCA/odoo-community.org/blob/master/website/Contribution/CONTRIBUTING.rst) que es la base de nuestras políticas de contribución.

> Antes de poder hacer una contribución, si es la primera que realizas, debes crear un **issue** explicando el problema e indicando que harás un **PR**.
