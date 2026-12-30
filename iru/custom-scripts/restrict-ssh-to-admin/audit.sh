#!/bin/bash
#
# Title:            Restrict SSH to Admin (Audit)
# Description:      Fails unless Remote Login (SSH) is on AND the SSH access group
#                   contains only SSH_ACCOUNT. With no access group, every local
#                   user could log in over SSH.
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    SSH_ACCOUNT below. Keep it identical in remediation.sh.
# Suggested run:    Daily.
# Requirements:     macOS 11+; runs as root. On macOS 13+ `systemsetup` needs the
#                   Iru agent to have Full Disk Access.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/enable-ssh-for-admin.sh (check step)
#

SSH_ACCOUNT="[INSERT_ADMIN_USER]"

if [[ -z "$SSH_ACCOUNT" || "$SSH_ACCOUNT" == "[INSERT_"* ]]; then
    echo "FAIL: SSH_ACCOUNT is not configured."
    exit 1
fi
if ! /usr/bin/id "$SSH_ACCOUNT" &>/dev/null; then
    echo "FAIL: account '$SSH_ACCOUNT' does not exist."
    exit 1
fi

remoteLogin=$(/usr/sbin/systemsetup -getremotelogin 2>/dev/null)
if [[ "$remoteLogin" != *": On"* ]]; then
    echo "FAIL: Remote Login is not on (${remoteLogin:-no answer from systemsetup})."
    exit 1
fi

members=$(/usr/bin/dscl . -read /Groups/com.apple.access_ssh GroupMembership 2>/dev/null | /usr/bin/sed 's/^GroupMembership: *//')
if [[ "$members" != "$SSH_ACCOUNT" ]]; then
    echo "FAIL: SSH access group is '${members:-missing or empty}'; expected only '$SSH_ACCOUNT'."
    exit 1
fi

echo "PASS: Remote Login is on and restricted to '$SSH_ACCOUNT'."
exit 0
