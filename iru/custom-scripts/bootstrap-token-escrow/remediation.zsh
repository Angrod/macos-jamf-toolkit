#!/bin/zsh
#
# Title:            Bootstrap Token Escrow (Remediation)
# Description:      Escrows the Bootstrap Token to MDM using an admin account that
#                   holds a SecureToken.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.zsh fails.
#                   Exit 0 = escrowed; exit 1 = could not escrow.
# Configuration:    ADMIN_USER and ADMIN_PASSWORD below.
#                   SECURITY: Iru scripts have no hidden parameters, so anyone who
#                   can view this library item can read the password. Use a
#                   dedicated admin account, scope the item narrowly, rotate the
#                   password once the fleet is escrowed, then remove the item.
# Requirements:     macOS 10.15+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      provisioning-workflows/escrow-bootstrap-token.zsh
#

ADMIN_USER="[INSERT_ADMIN_USER]"
ADMIN_PASSWORD="[INSERT_ADMIN_PASSWORD]"

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }
tokenStatus() { /usr/bin/profiles status -type bootstraptoken 2>&1; }

if [[ "$(tokenStatus)" == *"escrowed to server: YES"* ]]; then
    log "Bootstrap Token already escrowed."
    exit 0
fi
if [[ "$(tokenStatus)" == *"supported on server: NO"* ]]; then
    log "ERROR: The MDM server does not support Bootstrap Token."
    exit 1
fi
if [[ -z "$ADMIN_USER" || -z "$ADMIN_PASSWORD" || "$ADMIN_USER" == "[INSERT_"* || "$ADMIN_PASSWORD" == "[INSERT_"* ]]; then
    log "ERROR: ADMIN_USER and ADMIN_PASSWORD are not configured."
    exit 1
fi

# Pass credentials through the environment so quotes, $ or [ in the password
# can't break (or inject into) the expect script.
export BT_USER="$ADMIN_USER" BT_PASS="$ADMIN_PASSWORD"

/usr/bin/expect <<'EXPECT' >/dev/null
set timeout 60
spawn /usr/bin/profiles install -type bootstraptoken
expect "Enter the admin user name:"
send -- "$env(BT_USER)\r"
expect "Enter the password for user*"
send -- "$env(BT_PASS)\r"
expect eof
EXPECT
unset BT_USER BT_PASS

if [[ "$(tokenStatus)" == *"escrowed to server: YES"* ]]; then
    log "Bootstrap Token escrowed to MDM."
    exit 0
fi

log "ERROR: Escrow failed. Is $ADMIN_USER an admin with a SecureToken, and is the password correct?"
exit 1
