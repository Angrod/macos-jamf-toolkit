#!/bin/bash
#
# Title:            Remove macOS Installers (Audit)
# Description:      Fails when a leftover "Install macOS *.app" or "Install OS X
#                   *.app" (12 GB+ each) sits in /Applications, ignoring the one
#                   named in KEEP_INSTALLER.
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    KEEP_INSTALLER below. Keep it identical in remediation.sh.
# Suggested run:    Daily.
# Requirements:     macOS 11+.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      utilities-and-maintenance/remove-macos-installers.sh (check step)
#

# Installer to leave in place, e.g. "Install macOS Sequoia.app"; empty keeps none.
KEEP_INSTALLER=""

keep="${KEEP_INSTALLER:+${KEEP_INSTALLER%.app}.app}"

shopt -s nullglob
found=()
for installer in "/Applications/Install macOS "*.app "/Applications/Install OS X "*.app; do
    name=$(/usr/bin/basename "$installer")
    [[ -n "$keep" && "$name" == "$keep" ]] && continue
    found+=("$name")
done

if (( ${#found[@]} > 0 )); then
    echo "FAIL: leftover installer(s): ${found[*]}"
    exit 1
fi

echo "PASS: no leftover macOS installers."
exit 0
