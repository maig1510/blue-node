#!/usr/bin/env bash
# Set up and start a blue-node server: writes .env (see .env.example) and
# runs the compose stack next to this script.
#
#   ./setup.sh            ask, write .env, start, create the first account
#   ./setup.sh --yes      take the suggested answers without asking
#   ./setup.sh --dev      development from this checkout (compose.dev.yml)
#   ./setup.sh --no-start only write .env
#
# Safe to run again: the answers already in .env are offered as the
# defaults, and a password once generated is never replaced - the database
# took it when it was created, and a new one would lock api and ingest out.
# Settings it does not ask about (API_BIND, ...) are left as they are, and
# the first account is created only while there is none.

set -euo pipefail

cd "$(dirname "$0")"

ENV_FILE=.env
assume_yes=false
dev=false
start=true

# The comment at the top of this file, up to its first blank line.
usage() {
    awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"
}

for arg in "$@"; do
    case "$arg" in
        -y|--yes) assume_yes=true ;;
        --dev) dev=true ;;
        --no-start) start=false ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown option: $arg" >&2; usage >&2; exit 2 ;;
    esac
done

say() { printf '%s\n' "$*"; }
die() { printf 'setup: %s\n' "$*" >&2; exit 1; }

# ---- compose ---------------------------------------------------------------

# podman first: where both exist, `docker` is often podman's emulation.
# COMPOSE="docker compose" ./setup.sh picks one explicitly.
if [ -z "${COMPOSE:-}" ]; then
    if command -v podman >/dev/null 2>&1; then
        COMPOSE="podman compose"
    elif command -v docker >/dev/null 2>&1; then
        COMPOSE="docker compose"
    else
        die "neither podman nor docker is installed"
    fi
fi
read -r -a compose <<< "$COMPOSE"

# ---- .env, read as data --------------------------------------------------

# The value of KEY in .env, or nothing. Never `source`d: it is configuration,
# not a script, and a value may hold characters a shell would act on.
env_get() {
    [ -f "$ENV_FILE" ] || return 0
    awk -v key="$1" 'index($0, key "=") == 1 { value = substr($0, length(key) + 2) } END { printf "%s", value }' "$ENV_FILE"
}

# Set KEY=VALUE in .env: replaces the line, or its commented-out example
# from .env.example, or appends. Written through a private temporary file.
env_set() {
    local key=$1 value=$2 tmp
    tmp=$(mktemp "$ENV_FILE.XXXXXX")
    awk -v key="$key" -v value="$value" '
        !done && (index($0, key "=") == 1 || index($0, "#" key "=") == 1) {
            print key "=" value; done = 1; next
        }
        { print }
        END { if (!done) print key "=" value }
    ' "$ENV_FILE" > "$tmp"
    mv "$tmp" "$ENV_FILE"
}

# ask "question" default: prints the answer, or the default when the
# question is skipped (--yes) or answered with an empty line. The question
# goes to stderr (read -p does that itself), the answer alone to stdout.
ask() {
    local answer
    if $assume_yes; then
        answer=$2
        printf '%s: %s\n' "$1" "$answer" >&2
    else
        read -r -p "$1 [$2]: " answer || true
        answer=${answer:-$2}
    fi
    printf '%s' "$answer"
}

umask 077
if [ ! -f "$ENV_FILE" ]; then
    cp .env.example "$ENV_FILE"
    say "Created $ENV_FILE from .env.example"
fi
chmod 600 "$ENV_FILE"

# ---- database password ---------------------------------------------------

if [ -z "$(env_get POSTGRES_PASSWORD)" ]; then
    env_set POSTGRES_PASSWORD "$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')"
    say "Generated the database password"
fi

# ---- the broker address handed to nodes ----------------------------------

# This host's address on the network its default route leaves through: on a
# home server, the LAN address the nodes on the WiFi reach.
lan_address() {
    ip -4 route get 1.1.1.1 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "src") { print $(i + 1); exit } }'
}

current_uri=$(env_get MQTT_PUBLIC_URI)
current_host=${current_uri#mqtt://}
current_host=${current_host%:1883}
host=$(ask "Address of this server on the nodes' WiFi" "${current_host:-$(lan_address)}")
case "$host" in
    ""|*[[:space:]/:]*) die "expected an IP address or a host name, got '$host'" ;;
esac
env_set MQTT_PUBLIC_URI "mqtt://$host:1883"

# ---- time zone -----------------------------------------------------------

host_timezone() {
    timedatectl show -p Timezone --value 2>/dev/null && return
    [ -f /etc/timezone ] && cat /etc/timezone && return
    readlink /etc/localtime 2>/dev/null | sed -n 's|.*/zoneinfo/||p'
}

current_tz=$(env_get HISTORY_TIMEZONE)
tz=$(ask "Time zone of the tanks" "${current_tz:-$(host_timezone)}")
# The api checks the name itself and refuses to start on an unknown one;
# checking here too saves a start that would only fail.
if [ -d /usr/share/zoneinfo ] && [ ! -f "/usr/share/zoneinfo/$tz" ]; then
    die "unknown time zone '$tz', expected e.g. Europe/Bratislava"
fi
env_set HISTORY_TIMEZONE "$tz"

# ---- which compose files ---------------------------------------------------

if $dev; then
    env_set COMPOSE_FILE compose.yml:compose.dev.yml
fi

say "Wrote $ENV_FILE"
$start || exit 0

# ---- start ---------------------------------------------------------------

# podman compose hands the work to docker-compose, which talks to podman's
# API socket. Checked as a file: `podman info` reports the socket as existing
# even when nothing listens. DOCKER_HOST names another socket on purpose.
if [ "${compose[0]}" = podman ] && [ -z "${DOCKER_HOST:-}" ]; then
    socket=$(podman info --format '{{.Host.RemoteSocket.Path}}')
    [ -S "${socket#unix://}" ] ||
        die "podman compose needs podman's API socket: systemctl --user enable --now podman.socket"
fi

"${compose[@]}" up -d --wait

# ---- the first account ---------------------------------------------------

# Every later account can be made from the app (an editor invites viewers);
# the first one only here. Only when there is none yet, so running this
# again never asks twice.
admin=("${compose[@]}" exec api blue-node-admin)
if [ -z "$("${compose[@]}" exec -T api blue-node-admin list-users --quiet)" ]; then
    if $assume_yes; then
        say ""
        say "There is no account yet. Create the first one, an editor, with:"
        say "  $COMPOSE exec api blue-node-admin create-user <name> --role editor"
    else
        say ""
        say "The first account, an editor: it signs in to the app and can set up"
        say "devices and tanks and invite others."
        while :; do
            name=$(ask "Username" "$(id -un)")
            # It asks for the password itself, on this terminal.
            "${admin[@]}" create-user "$name" --role editor && break
        done
    fi
fi

say ""
say "blue-node is running. In the app, use this server address:"
say "  http://$host:8000"

if [ "${compose[0]}" = podman ]; then
    say ""
    say "Rootless podman starts nothing at boot by itself. To bring the stack back"
    say "after a restart of this machine:"
    say "  systemctl --user enable podman-restart.service"
    say "  loginctl enable-linger \"\$USER\""
fi
