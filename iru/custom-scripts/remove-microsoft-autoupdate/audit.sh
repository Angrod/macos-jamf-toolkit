#!/bin/bash
#
# Title:            Remove Microsoft AutoUpdate (Audit)
# Description:      Fails when Microsoft AutoUpdate (MAU) is installed, for fleets
#                   where Iru Auto Apps or another central process patches Office.
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    None.
# Suggested run:    Daily (Office installers can bring MAU back).
# Requirements:     macOS 11+.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/extension-attributes/microsoft-autoupdate-present.sh
#

mauApp="/Library/Application Support/Microsoft/MAU2.0/Microsoft AutoUpdate.app"

if [[ -e "$mauApp" ]]; then
    echo "FAIL: Microsoft AutoUpdate is installed."
    exit 1
fi

echo "PASS: Microsoft AutoUpdate is not installed."
exit 0
