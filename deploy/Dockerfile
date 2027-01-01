# The official image already brings wkhtmltopdf 0.12.6.1 (patched Qt) and python3-stdnum.
# Floating tag: "build --pull" takes the latest Odoo 18 image.
FROM odoo:18.0
USER root
RUN apt-get update && apt-get install -y --no-install-recommends python3-pycountry \
    && rm -rf /var/lib/apt/lists/*
USER odoo
