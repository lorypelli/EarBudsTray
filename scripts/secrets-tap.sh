#!/usr/bin/env bash

handle_sigint() {
    printf "\n"
    exit 1
}

start_spinner() {
    while true; do
        echo -n "."
        sleep 1
    done
}

trap handle_sigint SIGINT

REPOSITORY="lorypelli/EarBudsTray"
TAP="lorypelli/homebrew-tap"

if gh secret list -R "$REPOSITORY" | grep -q "^TAP_KEY"; then
    echo -e "\x1b[1;31m[ERROR]\x1b[0m Please remove the TAP_KEY secret before running this script, run: gh secret delete TAP_KEY -R $REPOSITORY"
    exit 1
fi

DIRECTORY="$(mktemp -d)"

trap 'rm -rf "${DIRECTORY:?}"' EXIT

start_spinner &

PID="$!"

ssh-keygen -t ed25519 -N "" -f "$DIRECTORY/key" > /dev/null &&
    gh repo deploy-key add "$DIRECTORY/key.pub" -R "$TAP" --allow-write --title EarBudsTray > /dev/null &&
    gh secret set TAP_KEY -R "$REPOSITORY" < "$DIRECTORY/key" > /dev/null

EXIT="$?"

kill "$PID" 2> /dev/null
wait "$PID" 2> /dev/null
printf "\n"

if [[ "$EXIT" -ne 0 ]]; then
    echo -e "\x1b[1;31m[ERROR]\x1b[0m Failed adding the deploy key!"
    exit 1
fi

echo -e "\x1b[1;32m[SUCCESS]\x1b[0m Added the deploy key to the tap and TAP_KEY to GitHub!"
