#!/bin/zsh
#
# Title:            Bootstrap Token Escrow (Audit)
# Description:      Fails when the Mac's Bootstrap Token isn't escrowed to MDM.
#                   macOS normally escrows it by itself when the first SecureToken
#                   user logs in, so this mainly catches Macs enrolled before that
#                   was possible or where it silently failed.
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.zsh in this folder).
# Configuration:    None.
# Suggested run:    Daily.
# Requirements:     macOS 10.15+ enrolled in Iru.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/extension-attributes/bootstrap-token-status.zsh
#

tokenStatus=$(/usr/bin/profiles status -type bootstraptoken 2>&1)

if [[ "$tokenStatus" == *"escrowed to server: YES"* ]]; then
    echo "PASS: Bootstrap Token is escrowed."
    exit 0
fi

if [[ "$tokenStatus" == *"supported on server: NO"* ]]; then
    echo "FAIL: the MDM server reports no Bootstrap Token support."
    exit 1
fi

echo "FAIL: Bootstrap Token is not escrowed."
exit 1
