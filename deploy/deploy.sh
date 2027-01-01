#!/usr/bin/env bash
# Updates the code and the installed modules of this repository. A failure leaves Odoo stopped.
set -euo pipefail

main() {
    cd "$(dirname "$(readlink -f "$0")")"
    set -a; . ./.env; set +a

    git fetch origin 18.0
    docker compose build --pull
    docker compose up -d --wait db
    docker compose stop odoo

    mkdir -p backups
    stamp=$(date +%Y%m%d-%H%M%S)
    docker compose exec -T db pg_dump -U odoo -Fc "$ODOO_DB" > "backups/$ODOO_DB-$stamp.dump"
    echo "Previous commit: $(git rev-parse HEAD)"
    git merge --ff-only origin/18.0

    # -u reloads Python, XML, CSV and views; modules that are not installed are ignored.
    modules=$(cd .. && ls */__manifest__.py | cut -d/ -f1 | paste -sd,)
    docker compose run --rm -T odoo odoo -d "$ODOO_DB" -u "$modules" --stop-after-init --no-http
    docker compose up -d odoo
}

# Everything is read before it runs: git may replace this file in the middle.
main; exit
