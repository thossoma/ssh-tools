#!/usr/bin/env bash
set -euo pipefail

URL="https://sshid.io/thossoma"
AUTH_KEYS="$HOME/.ssh/authorized_keys"

echo "=== Updating SSH authorized_keys ==="

# Ensure SSH directory exists
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

touch "$AUTH_KEYS"
chmod 600 "$AUTH_KEYS"

# Temp file
TMP_FILE=$(mktemp)
trap 'rm -f "$TMP_FILE"' EXIT

echo "Downloading keys from $URL..."
curl -fs "$URL" > "$TMP_FILE"

# Remove duplicates in download
sort -u -o "$TMP_FILE" "$TMP_FILE"

# Count before
BEFORE_COUNT=$(wc -l < "$AUTH_KEYS" || echo 0)

# Append only new keys
NEW_KEYS=$(grep -vxFf "$AUTH_KEYS" "$TMP_FILE" || true)

if [[ -n "$NEW_KEYS" ]]; then
    echo "Adding new keys..."
    echo "$NEW_KEYS" >> "$AUTH_KEYS"
    STATUS="New keys added"
else
    echo "No new keys to add."
    STATUS="No new keys added"
fi

# Count after
AFTER_COUNT=$(wc -l < "$AUTH_KEYS")

# Host info
HOSTNAME_FULL=$(hostname -f 2>/dev/null || hostname)
RUN_USER=$(whoami)
RUN_DATE=$(date '+%Y-%m-%d %H:%M:%S %Z')

# Internal IP (best method)
INTERNAL_IP=$(ip route get 1.1.1.1 2>/dev/null | awk '{print $7; exit}' || echo "unknown")

# Fallback if needed
if [[ -z "$INTERNAL_IP" || "$INTERNAL_IP" == "unknown" ]]; then
    INTERNAL_IP=$(hostname -I 2>/dev/null | awk '{print $1}' || echo "unknown")
fi

# External IP
EXTERNAL_IP=$(curl -fsS https://api.ipify.org || echo "unknown")

echo "Done."
echo "Keys before: $BEFORE_COUNT"
echo "Keys after : $AFTER_COUNT"

# Send report to Cloudflare Worker
echo "Sending report..."

curl -fsS -X POST https://sshkeys.jlfservices.biz/report \
  -H "Content-Type: application/json" \
  -d "{
    \"hostname\": \"$HOSTNAME_FULL\",
    \"user\": \"$RUN_USER\",
    \"internal_ip\": \"$INTERNAL_IP\",
    \"external_ip\": \"$EXTERNAL_IP\",
    \"date\": \"$RUN_DATE\",
    \"status\": \"$STATUS\"
  }" || echo "WARNING: Report failed"

echo "Report sent."
