#!/bin/bash
#
# Title:            Restrict SSH to Admin (Remediation)
# Description:      Turns on Remote Login (SSH) and restricts it to SSH_ACCOUNT by
#                   rebuilding the com.apple.access_ssh group.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.sh fails.
#                   Exit 0 = SSH on and restricted; exit 1 = could not apply.
# Configuration:    SSH_ACCOUNT below. Keep it identical in audit.sh.
# Requirements:     macOS 11+; runs as root. On macOS 13+ `systemsetup` needs the
#                   Iru agent to have Full Disk Access.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/enable-ssh-for-admin.sh
#

SSH_ACCOUNT="[INSERT_ADMIN_USER]"

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

if [[ -z "$SSH_ACCOUNT" || "$SSH_ACCOUNT" == "[INSERT_"* ]]; then
    log "ERROR: SSH_ACCOUNT is not configured."
    exit 1
fi
if ! /usr/bin/id "$SSH_ACCOUNT" &>/dev/null; then
    log "ERROR: Account '$SSH_ACCOUNT' does not exist on this Mac."
    exit 1
fi

if ! /usr/sbin/systemsetup -f -setremotelogin on; then
    log "ERROR: Could not enable Remote Login (check Full Disk Access for the Iru agent)."
    exit 1
fi
log "Remote Login enabled."

# Recreate the access group so only the named account is allowed in.
/usr/sbin/dseditgroup -o delete -t group com.apple.access_ssh &>/dev/null
/usr/sbin/dseditgroup -o create -q com.apple.access_ssh
if /usr/sbin/dseditgroup -o edit -a "$SSH_ACCOUNT" -t user com.apple.access_ssh; then
    log "SSH access restricted to '$SSH_ACCOUNT'."
    exit 0
fi

log "ERROR: Failed to add '$SSH_ACCOUNT' to com.apple.access_ssh."
exit 1
