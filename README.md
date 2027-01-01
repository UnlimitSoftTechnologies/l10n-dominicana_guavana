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

### Otros repositorios de addons (opcional)

Para montar otro repositorio, por ejemplo uno privado, clonarlo en el servidor y configurar, sin versionar nada aquí:

- `deploy/compose.override.yml`: el volumen que lo monta en el contenedor.
- `deploy/odoo.conf`: agregar esa ruta a `addons_path`.
- `deploy/.env`: `EXTRA_REPOS` con la ruta del clon, para que `deploy.sh` lo actualice y revierta.
- `deploy/extra-requirements.txt`: sus dependencias de Python, si tiene.

Preparación del servidor, una sola vez:

1. Instalar Docker y clonar este repositorio en `/opt/odoo/repo`.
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

Cada push a `18.0` ejecuta `deploy/deploy.sh` en el servidor: respalda la base de datos y los archivos adjuntos
(filestore), descarga el código, actualiza los módulos (`-u`) y reinicia Odoo.

Si la actualización o el arranque fallan, el script restaura el código, la imagen, la base de datos y el filestore
anteriores. Si la restauración también falla, hay que hacerla a mano desde `deploy/backups/`. Se conservan los
últimos 5 respaldos, en el mismo servidor: conviene copiarlos además a otro sitio.

## Contribuciones

Antes de hacer una contribución al repositorio a través de un PR, les recomendamos pasar por el [historial de commits de Odoo](https://github.com/odoo/odoo/commits/11.0) donde podrán visualizar el esquema el cual seguirá este repositorio.

También, antes de cualquier publicación deben leer la [guía de Contribución de OCA](https://github.com/OCA/odoo-community.org/blob/master/website/Contribution/CONTRIBUTING.rst) que es la base de nuestras políticas de contribución.

> Antes de poder hacer una contribución, si es la primera que realizas, debes crear un **issue** explicando el problema e indicando que harás un **PR**.
