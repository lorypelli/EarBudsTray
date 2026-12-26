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

FILE_PATH=".env"

if grep -qs "^SIGNING_CERTIFICATE=[^[:space:]]" "$FILE_PATH"; then
    echo -e "\x1b[1;31m[ERROR]\x1b[0m Please remove SIGNING_CERTIFICATE from the .env file before running this script!"
    exit 1
fi

start_spinner &

PID="$!"

PASSWORD="$(uuidgen)"

CERTIFICATE="$(openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -subj "/CN=EarBudsTray" -addext "keyUsage=critical,digitalSignature" -addext "extendedKeyUsage=critical,codeSigning" -keyout /dev/stdout 2> /dev/null | openssl pkcs12 -export -passout "pass:$PASSWORD" | base64)"

kill "$PID" 2> /dev/null
wait "$PID" 2> /dev/null
printf "\n"

if [[ -z "$CERTIFICATE" ]]; then
    echo -e "\x1b[1;31m[ERROR]\x1b[0m Failed generating the certificate!"
    exit 1
fi

CONTENT="$(grep -sv "^SIGNING_" "$FILE_PATH")"

if ! printf "%s\nSIGNING_CERTIFICATE=%s\nSIGNING_PASSWORD=%s\n" "$CONTENT" "$CERTIFICATE" "$PASSWORD" > "$FILE_PATH"; then
    echo -e "\x1b[1;31m[ERROR]\x1b[0m Failed writing the certificate to the .env file!"
    exit 1
fi

if ! gh secret set -f "$FILE_PATH"; then
    echo -e "\x1b[1;31m[ERROR]\x1b[0m Failed uploading the secrets, run: gh secret set -f .env"
    exit 1
fi

echo -e "\x1b[1;32m[SUCCESS]\x1b[0m Added the certificate to the .env file and to GitHub!"
