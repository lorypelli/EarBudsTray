#!/usr/bin/env bash

VERSION="1.5.1"
DIRECTORY=".build/simpleble"

for NAME in simplecble_android-arm64-v8a simpleble_android_plugins; do
    FILE_PATH="$DIRECTORY/$VERSION/$NAME.zip"
    URL="https://github.com/simpleble/simpleble/releases/download/v$VERSION/lib$NAME.zip"

    if [[ ! -f "$FILE_PATH" ]] && ! curl -sSfL --create-dirs --remove-on-error -o "$FILE_PATH" "$URL"; then
        echo -e "\x1b[1;31m[ERROR]\x1b[0m Failed downloading $URL!"
        exit 1
    fi

    if ! unzip -oq "$FILE_PATH" -d "$DIRECTORY"; then
        echo -e "\x1b[1;31m[ERROR]\x1b[0m Failed extracting $FILE_PATH!"
        exit 1
    fi
done

if ! echo 'module CSimpleBLE { header "simplecble/simplecble.h" export * }' > "$DIRECTORY/static/include/module.modulemap"; then
    echo -e "\x1b[1;31m[ERROR]\x1b[0m Failed writing the module map!"
    exit 1
fi

echo -e "\x1b[1;32m[SUCCESS]\x1b[0m SimpleBLE is ready!"
