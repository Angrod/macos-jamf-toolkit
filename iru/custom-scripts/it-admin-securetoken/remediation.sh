#!/bin/bash
#
# Title:            IT Admin SecureToken (Remediation)
# Description:      Grants a SecureToken to the IT admin account using another
#                   account that already holds one. It doesn't create the account:
#                   create it with Iru's local admin setting during enrollment.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.zsh fails.
#                   Exit 0 = token granted; exit 1 = could not grant.
# Configuration:    ADMIN_ACCOUNT (keep identical in audit.zsh), ADMIN_PASSWORD,
#                   TOKEN_HOLDER and TOKEN_HOLDER_PASSWORD below.
#                   SECURITY: Iru scripts have no hidden parameters, so anyone who
#                   can view this library item can read both passwords. Scope it
#                   narrowly and rotate the passwords once the fleet is fixed.
# Requirements:     macOS 11+ on APFS; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      provisioning-workflows/grant-securetoken.sh
#

ADMIN_ACCOUNT="[INSERT_ADMIN_USER]"
ADMIN_PASSWORD="[INSERT_ADMIN_PASSWORD]"
TOKEN_HOLDER="[INSERT_TOKEN_HOLDER_USER]"
TOKEN_HOLDER_PASSWORD="[INSERT_TOKEN_HOLDER_PASSWORD]"

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

for value in "$ADMIN_ACCOUNT" "$ADMIN_PASSWORD" "$TOKEN_HOLDER" "$TOKEN_HOLDER_PASSWORD"; do
    if [[ -z "$value" || "$value" == "[INSERT_"* ]]; then
        log "ERROR: The account and password settings are not configured."
        exit 1
    fi
done

if ! /usr/bin/dscl . -read "/Users/$ADMIN_ACCOUNT" RecordName &>/dev/null; then
    log "ERROR: '$ADMIN_ACCOUNT' does not exist. Create it with Iru's local admin setting first."
    exit 1
fi

if [[ "$(/usr/sbin/sysadminctl -secureTokenStatus "$ADMIN_ACCOUNT" 2>&1)" == *"ENABLED"* ]]; then
    log "'$ADMIN_ACCOUNT' already has a SecureToken."
    exit 0
fi

log "Granting a SecureToken to '$ADMIN_ACCOUNT' using '$TOKEN_HOLDER'."
/usr/sbin/sysadminctl -secureTokenOn "$ADMIN_ACCOUNT" -password "$ADMIN_PASSWORD" \
    -adminUser "$TOKEN_HOLDER" -adminPassword "$TOKEN_HOLDER_PASSWORD" &>/dev/null

if [[ "$(/usr/sbin/sysadminctl -secureTokenStatus "$ADMIN_ACCOUNT" 2>&1)" == *"ENABLED"* ]]; then
    log "SecureToken granted to '$ADMIN_ACCOUNT'."
    exit 0
fi

log "ERROR: Could not grant a SecureToken to '$ADMIN_ACCOUNT'. Check both sets of credentials."
exit 1
