# SPDX-License-Identifier: MIT
# The runner of Gitea's jobs in k3s-dev's GARM. Jobs run right in this container, beside a rootless Docker sidecar.
# docs/k3s/garm.md in k8s-gitops says how the pod works.

FROM docker.io/gitea/runner:6.2.1 AS runner

FROM docker.io/library/node:24.24.0-slim AS node

FROM docker.io/library/docker:29.10.2-cli AS docker

FROM docker.io/library/ubuntu:26.04

# Jobs get the same build tools as in garm-github-k8s-runner, so that they don't depend on Ubuntu's mirrors.
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates curl gcc git jq libc6-dev make openssh-client sudo unzip xz-utils zstd \
    && rm -rf /var/lib/apt/lists/*

# The uid that the pod and its Docker sidecar run as. /etc/gitea-runner/config.yaml puts its files under /runner.
RUN useradd --uid 1001 --create-home --shell /bin/bash runner \
    && echo 'runner ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/runner

COPY --from=runner /usr/local/bin/gitea-runner /usr/local/bin/
# Actions such as actions/checkout run on it.
COPY --from=node /usr/local/bin/node /usr/local/bin/
COPY --from=docker /usr/local/bin/docker /usr/local/bin/
COPY --from=docker /usr/local/libexec/docker/cli-plugins /usr/local/libexec/docker/cli-plugins

COPY config.yaml /etc/gitea-runner/
COPY --chmod=755 entrypoint.sh /usr/local/bin/

USER 1001

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
