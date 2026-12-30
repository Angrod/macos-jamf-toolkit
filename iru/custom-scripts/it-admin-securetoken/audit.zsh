#!/bin/zsh
#
# Title:            IT Admin SecureToken (Audit)
# Description:      Fails when the IT admin account is missing or has no
#                   SecureToken (without one it can't unlock FileVault or approve
#                   some changes). Also reports whether the account is hidden.
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    ADMIN_ACCOUNT below. Keep it identical in remediation.sh.
# Suggested run:    Daily.
# Requirements:     macOS 11+ on APFS.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/extension-attributes/local-admin-account-status.zsh
#

ADMIN_ACCOUNT="[INSERT_ADMIN_USER]"

if [[ -z "$ADMIN_ACCOUNT" || "$ADMIN_ACCOUNT" == "[INSERT_"* ]]; then
    echo "FAIL: ADMIN_ACCOUNT is not configured."
    exit 1
fi

if ! /usr/bin/dscl . -read "/Users/$ADMIN_ACCOUNT" RecordName &>/dev/null; then
    echo "FAIL: account '$ADMIN_ACCOUNT' does not exist."
    exit 1
fi

if [[ "$(/usr/bin/dscl . -read "/Users/$ADMIN_ACCOUNT" IsHidden 2>/dev/null)" == *": 1"* ]]; then
    hideStatus="hidden"
else
    hideStatus="not hidden"
fi

if [[ "$(/usr/sbin/sysadminctl -secureTokenStatus "$ADMIN_ACCOUNT" 2>&1)" != *"ENABLED"* ]]; then
    echo "FAIL: '$ADMIN_ACCOUNT' exists ($hideStatus) but has no SecureToken."
    exit 1
fi

echo "PASS: '$ADMIN_ACCOUNT' exists ($hideStatus) and has a SecureToken."
exit 0
