# The official image already brings wkhtmltopdf 0.12.6.1 (patched Qt) and python3-stdnum.
# Floating tag: "build --pull" takes the latest Odoo 18 image.
FROM odoo:18.0
USER root
RUN apt-get update && apt-get install -y --no-install-recommends python3-pycountry \
    && rm -rf /var/lib/apt/lists/*
# Optional and not versioned: Python packages of other addons mounted on this server. The
# brackets let the file be missing. --ignore-installed: pip cannot uninstall Debian packages.
COPY Dockerfile extra-requirements.tx[t] /tmp/build/
RUN if [ -f /tmp/build/extra-requirements.txt ]; then \
        pip3 install --no-cache-dir --break-system-packages --ignore-installed \
            -r /tmp/build/extra-requirements.txt; fi
USER odoo
