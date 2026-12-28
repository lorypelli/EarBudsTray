#!/usr/bin/env bash

FILE_PATH=".env"

if grep -qs "^DEVELOPMENT_TEAM=[^[:space:]]" "$FILE_PATH"; then
    echo -e "\x1b[1;32m[SUCCESS]\x1b[0m The team is already in the .env file!"
    exit 0
fi

TEAM="$(defaults read com.apple.dt.Xcode IDEProvisioningTeamByIdentifier 2> /dev/null | grep -m 1 -oE 'teamID = "?[A-Z0-9]+' | grep -oE '[A-Z0-9]+$')"

if [[ -z "$TEAM" ]]; then
    echo -e "\x1b[1;33m[WARNING]\x1b[0m No team found, add your Apple ID in Xcode to run on iPhone and iPad!"
    exit 0
fi

CONTENT="$(grep -sv "^DEVELOPMENT_TEAM=" "$FILE_PATH")"

if ! printf "%s\nDEVELOPMENT_TEAM=%s\n" "$CONTENT" "$TEAM" > "$FILE_PATH"; then
    echo -e "\x1b[1;31m[ERROR]\x1b[0m Failed writing the team to the .env file!"
    exit 1
fi

echo -e "\x1b[1;32m[SUCCESS]\x1b[0m Added the team to the .env file!"
