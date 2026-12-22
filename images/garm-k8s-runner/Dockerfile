# SPDX-License-Identifier: MIT

FROM ghcr.io/actions/actions-runner:2.339.1

USER root

# The jobs of pi-platform, wallet-app and alerts-slack-proxy need gcc, libc6-dev, make and zstd. Installed here, a job
# doesn't depend on Ubuntu's mirrors, one of which once held a job for 13 minutes.
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl gcc libc6-dev make zstd \
    && apt-get clean

COPY entrypoint.sh /usr/local/bin/

RUN chmod +x /usr/local/bin/entrypoint.sh

USER 1001

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
