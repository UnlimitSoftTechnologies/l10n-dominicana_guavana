#!/usr/bin/env bash
# Backs up database and filestore, updates the code and the installed modules of the
# repositories and restarts Odoo. If the update or the start fails, everything is restored.
set -Eeuo pipefail

KEEP=5
HEALTH_TRIES=${HEALTH_TRIES:-60}

dc() { docker compose "$@"; }
in_volume() { dc run --rm -T --no-deps --entrypoint "$1" odoo "${@:2}"; }

# The login page loads the database registry, /web/health does not.
healthy() {
    local i
    for ((i = 0; i < HEALTH_TRIES; i++)); do
        [[ $(dc exec -T odoo curl -s -o /dev/null -w '%{http_code}' \
            "http://localhost:8069/web/login?db=$ODOO_DB") == 200 ]] && return 0
        sleep 2
    done
    echo "Odoo does not answer" >&2
    return 1
}

reset_repos() {
    local i
    for i in "${!REPOS[@]}"; do
        git -C "${REPOS[i]}" reset --hard "${previous[i]}" || return 1
    done
}

restore() {
    dc stop odoo &&
        reset_repos &&
        { [[ -z $old_image ]] || docker tag odoo-do:previous odoo-do:latest; } &&
        dc exec -T db pg_restore -U odoo --clean --if-exists --create --exit-on-error \
            -d postgres < "$dump" &&
        tar -tzf "$files" > /dev/null &&
        in_volume sh -c 'rm -rf "/var/lib/odoo/filestore/$1" && tar -C /var/lib/odoo/filestore -xzf -' \
            sh "$ODOO_DB" < "$files" &&
        dc up -d odoo &&
        healthy
}

rollback() {
    trap - ERR INT TERM
    echo "Deploy failed, restoring ${previous[*]}" >&2
    if restore; then
        echo "Previous version restored" >&2
    else
        echo "ROLLBACK FAILED. Restore by hand from $dump and $files" >&2
    fi
    exit 1
}

abort_backup() {
    trap - ERR INT TERM
    echo "Backup failed, nothing was updated" >&2
    rm -f "$dump" "$files"
    dc up -d odoo
    exit 1
}

main() {
    cd "$(dirname "$(readlink -f "$0")")"
    set -a; . ./.env; set +a
    # This repository and the ones of EXTRA_REPOS (.env), as paths relative to deploy/.
    REPOS=(.. ${EXTRA_REPOS:-})

    # A push to each repository starts a deploy: the second one waits.
    exec 9> .lock
    flock 9

    previous=()
    local repo
    for repo in "${REPOS[@]}"; do
        # rollback does "git reset --hard": never run over changes made on the server.
        git -C "$repo" diff --quiet HEAD || { echo "Local changes in $repo" >&2; exit 1; }
        git -C "$repo" fetch origin 18.0_release
        previous+=("$(git -C "$repo" rev-parse HEAD)")
    done
    old_image=$(docker images -q odoo-do:latest)
    [[ -z $old_image ]] || docker tag odoo-do:latest odoo-do:previous
    dc build --pull
    dc up -d --wait db

    mkdir -p backups
    stamp=$(date +%Y%m%d-%H%M%S)
    dump="backups/$ODOO_DB-$stamp.dump"
    files="backups/$ODOO_DB-$stamp-filestore.tar.gz"

    trap abort_backup ERR INT TERM
    dc stop odoo
    dc exec -T db pg_dump -U odoo -Fc "$ODOO_DB" > "$dump"
    in_volume tar -C /var/lib/odoo/filestore -czf - "$ODOO_DB" > "$files"
    tar -tzf "$files" > /dev/null

    trap rollback ERR INT TERM
    for repo in "${REPOS[@]}"; do
        git -C "$repo" merge --ff-only origin/18.0_release
    done
    # Again: the merge may have changed the Dockerfile.
    dc build
    # -u reloads Python, XML, CSV and views; modules that are not installed are ignored.
    modules=$(for repo in "${REPOS[@]}"; do (cd "$repo" && ls */__manifest__.py); done |
        cut -d/ -f1 | paste -sd,)
    dc run --rm -T odoo odoo -d "$ODOO_DB" -u "$modules" --stop-after-init --no-http
    dc up -d odoo
    healthy
    trap - ERR INT TERM

    local pattern
    for pattern in '*.dump' '*-filestore.tar.gz'; do
        ls -1t backups/"$ODOO_DB"-$pattern | tail -n +$((KEEP + 1)) | xargs -r rm -f --
    done
}

# Everything is read before it runs: git may replace this file in the middle.
main; exit
