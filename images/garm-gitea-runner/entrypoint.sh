#!/bin/bash
# SPDX-License-Identifier: MIT

# Registers with Gitea for one job, tells GARM about it and runs that job. GARM's Kubernetes provider sets the env vars,
# with the names that GitHub's runner uses: GITHUB_URL is Gitea's address here.

set -euo pipefail

: "${METADATA_URL:?}" "${CALLBACK_URL:?}" "${BEARER_TOKEN:?}" "${GITHUB_URL:?}" "${RUNNER_NAME:?}" "${RUNNER_LABELS:?}"

config=/etc/gitea-runner/config.yaml
callback=${CALLBACK_URL%/}
callback=${callback%/status}

# The token goes through a file descriptor, so it's in no command line.
garm() {
    curl --retry 5 --retry-delay 5 --retry-connrefused --fail --silent --show-error \
        --header @<(printf 'Authorization: Bearer %s' "$BEARER_TOKEN") "$@"
}

# GARM takes status, message and agent_id. A lost message is no reason to stop.
report() {
    jq -n --arg status "$1" --arg message "$2" --argjson agent_id "${3:-null}" '$ARGS.named' |
        garm --json @- "$callback/status" || echo "GARM did not take the status $1" >&2
}

fail() {
    echo "$1" >&2
    report failed "$1"
    exit 1
}

cd /runner

report installing "registering with Gitea"
# GARM hands it out once.
token=$(garm "$METADATA_URL/runner-registration-token/") || fail "no registration token from GARM"

for attempt in {1..6}; do
    if GITEA_RUNNER_REGISTRATION_TOKEN=$token gitea-runner --config "$config" register --no-interactive --ephemeral \
        --instance "$GITHUB_URL" --name "$RUNNER_NAME" --labels "$RUNNER_LABELS"; then
        break
    fi
    [[ $attempt -lt 6 ]] || fail "could not register with Gitea in $attempt attempts"
    sleep 5
done

agent_id=$(jq -e .id .runner) || fail "gitea-runner wrote no runner ID"
(
    # shellcheck source=/dev/null
    . /etc/os-release
    jq -n --arg os_name "$NAME" --arg os_version "$VERSION_ID" --argjson agent_id "$agent_id" '$ARGS.named'
) | garm --json @- "$callback/system-info/" || echo "GARM did not take the system info" >&2
report idle "runner successfully installed" "$agent_id"

# Jobs inherit the env, so GARM's token goes from it.
exec env --unset=BEARER_TOKEN --unset=METADATA_URL --unset=CALLBACK_URL \
    gitea-runner --config "$config" daemon
