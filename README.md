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

## Despliegue

El servidor (Docker, base de datos, respaldos y reversión) está en el repositorio `odoo-deploy`; prepararlo primero con
su README. Aquí solo está lo propio de este repositorio.

Dependencias de Python: `requirements.txt`. El país de la compañía debe ser República Dominicana **antes** de instalar
la contabilidad.

### 1. En GitHub

- Ramas `18.0_release` (pruebas) y `18.0` (producción).
- **Settings → Actions → General**: *Require approval for all external contributors*.
- **Settings → Rules → Rulesets**: exigir pull request con 1 aprobación en esas ramas.

### 2. Clonar en el servidor

Es público y no necesita llave:

```bash
git clone -b 18.0_release https://github.com/UnlimitSoftTechnologies/l10n-dominicana_guavana.git /opt/odoo/addons/l10n_do_accountant
```

En producción, usar `-b 18.0`. Después, en el servidor:

```bash
cd /opt/odoo/deploy && docker compose up -d --build --force-recreate odoo
```

Si `odoo-deploy` todavía no está configurado, seguir en su README en lugar de ejecutar ese comando.

### 3. Runner

Instalarlo cuando Odoo ya esté levantado.

En GitHub: este repositorio → **Settings → Actions → Runners → New self-hosted runner → Linux**.

```bash
mkdir ~/actions-runner-l10n_do_accountant && cd ~/actions-runner-l10n_do_accountant
```

Ejecutar los comandos de esa página, uno por línea, **sin repetir su `mkdir`**. `./config.sh` pregunta:

| Pregunta | Respuesta |
|---|---|
| runner group | `Enter` |
| name of runner | `Enter` |
| additional labels | `testing` o `production` (**obligatorio**) |
| name of work folder | `Enter` |

```bash
sudo ./svc.sh install
```

```bash
sudo ./svc.sh start
```

```bash
rm -f actions-runner-linux-x64-*.tar.gz
```

En GitHub debe aparecer `Idle` con su etiqueta.

### 4. Desplegar

Fusionar un pull request en `18.0_release` o `18.0`. `.github/workflows/deploy.yml` respalda la base de datos y los
adjuntos, instala `requirements.txt`, actualiza los módulos y reinicia Odoo; si algo falla, lo revierte. El resultado se
ve en **Actions**.

## Contribuciones

Antes de hacer una contribución al repositorio a través de un PR, les recomendamos pasar por el [historial de commits de Odoo](https://github.com/odoo/odoo/commits/11.0) donde podrán visualizar el esquema el cual seguirá este repositorio.

También, antes de cualquier publicación deben leer la [guía de Contribución de OCA](https://github.com/OCA/odoo-community.org/blob/master/website/Contribution/CONTRIBUTING.rst) que es la base de nuestras políticas de contribución.

> Antes de poder hacer una contribución, si es la primera que realizas, debes crear un **issue** explicando el problema e indicando que harás un **PR**.
