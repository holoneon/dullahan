#!/usr/bin/env bash

set -euo pipefail

platform="${1:?Missing target platform}"
destination="${2:?Missing destination directory}"

top="$(cd "$(dirname "$0")/.." && pwd)"
cache="$top/downloads"

version="152.0.6+g708dc14+chromium-152.0.7977.83"
base_url="https://cef-builds.spotifycdn.com"

case "$platform" in
    linux64)
        target="linux64"
        checksum="8f7596039f1a30fbcfc142a07a5fc7b5dc89fc95"
        ;;

    windows64)
        target="windows64"
        checksum="2381a9a518f8608b1f99d7130bddd6e570df0736"
        ;;

    *)
        echo "Unsupported stock CEF platform: $platform" >&2
        exit 1
        ;;
esac

filename="cef_binary_${version}_${target}.tar.bz2"

mkdir -p "$cache"

archive="$cache/$filename"

verify_archive()
{
    printf '%s  %s\n' "$checksum" "$1" | sha1sum -c -
}

if [[ ! -f "$archive" ]]; then
    echo "Downloading standard CEF distribution"

    curl --fail --location --retry 3 \
        --proto '=https' \
        --proto-redir '=https' \
        "$base_url/$filename" \
        -o "$archive.part"

    verify_archive "$archive.part"

    mv "$archive.part" "$archive"
fi

# Always verify cached archives before using them.
verify_archive "$archive"

if [[ "$target" == "linux64" ]]; then
    printf '%s  %s\n' \
        "43b3be39bfe8bfe3b9a7c3e666397d00d129f008792265400099af472a6c5305" \
        "$archive" | sha256sum -c -
fi

echo "SHA-256:"
sha256sum "$archive"

# Extract into a temporary directory first.
parent="$(dirname "$destination")"
mkdir -p "$parent"

temporary="$(mktemp -d "$parent/.cef.XXXXXX")"

trap 'rm -rf "$temporary"' EXIT

tar -xjf "$archive" \
    --strip-components=1 \
    -C "$temporary"

# Validate the extracted distribution.
test -f "$temporary/CMakeLists.txt"
test -d "$temporary/include"
test -d "$temporary/Release"
test -d "$temporary/Resources"
test -d "$temporary/libcef_dll"
test -f "$temporary/LICENSE.txt"

# Replace the previous extracted distribution.
rm -rf "$destination"
mv "$temporary" "$destination"

trap - EXIT

echo "Stock CEF installed in $destination"
