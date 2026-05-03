#!/usr/bin/env bash

set -euo pipefail

URL="https://sshid.io/thossoma"
AUTH_KEYS="$HOME/.ssh/authorized_keys"

echo "=== Updating SSH authorized_keys ==="

# Ensure .ssh directory and file exist with correct permissions
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

touch "$AUTH_KEYS"
chmod 600 "$AUTH_KEYS"

# Download keys to temp file
TMP_FILE=$(mktemp)

echo "Downloading keys from $URL..."
curl -fs "$URL" > "$TMP_FILE"

# Remove duplicates within download
sort -u -o "$TMP_FILE" "$TMP_FILE"

# Count before
BEFORE_COUNT=$(wc -l < "$AUTH_KEYS" || echo 0)

# Append only new keys
NEW_KEYS=$(grep -vxFf "$AUTH_KEYS" "$TMP_FILE" || true)

if [[ -n "$NEW_KEYS" ]]; then
    echo "Adding new keys..."
    echo "$NEW_KEYS" >> "$AUTH_KEYS"
else
    echo "No new keys to add."
fi

# Count after
AFTER_COUNT=$(wc -l < "$AUTH_KEYS")

echo "Done."
echo "Keys before: $BEFORE_COUNT"
echo "Keys after : $AFTER_COUNT"

# Cleanup
rm -f "$TMP_FILE"
