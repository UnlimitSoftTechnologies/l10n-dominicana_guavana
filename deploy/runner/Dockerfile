# Self-hosted GitHub runner that drives the Docker of the host to run deploy.sh.
FROM ghcr.io/actions/actions-runner:latest
# Owner of the clones on the host: deploy.sh writes in them.
ARG RUNNER_UID=1000
USER root
RUN apt-get update && apt-get install -y --no-install-recommends docker-compose-v2 \
    && rm -rf /var/lib/apt/lists/* \
    && if [ "$(id -u runner)" != "$RUNNER_UID" ]; then usermod -o -u "$RUNNER_UID" runner; fi \
    && chown -R runner /home/runner
USER runner
