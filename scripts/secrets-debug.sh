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

NAME="EarBudsTray Debug"

if security find-identity -p codesigning | grep -q "\"$NAME\""; then
    echo -e "\x1b[1;31m[ERROR]\x1b[0m Please remove the $NAME certificate from the keychain before running this script, run: security delete-identity -c '$NAME'"
    exit 1
fi

start_spinner &

PID="$!"

PASSWORD="$(uuidgen)"

CERTIFICATE="$(openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -subj "/CN=$NAME" -addext "keyUsage=critical,digitalSignature" -addext "extendedKeyUsage=critical,codeSigning" -keyout /dev/stdout 2> /dev/null | openssl pkcs12 -export -passout "pass:$PASSWORD" | base64)"

kill "$PID" 2> /dev/null
wait "$PID" 2> /dev/null
printf "\n"

if [[ -z "$CERTIFICATE" ]]; then
    echo -e "\x1b[1;31m[ERROR]\x1b[0m Failed generating the certificate!"
    exit 1
fi

if ! security import <(base64 -d <<< "$CERTIFICATE") -f pkcs12 -P "$PASSWORD" -T /usr/bin/codesign > /dev/null; then
    echo -e "\x1b[1;31m[ERROR]\x1b[0m Failed importing the certificate into the keychain!"
    exit 1
fi

echo -e "\x1b[1;32m[SUCCESS]\x1b[0m Added the certificate to the keychain!"
