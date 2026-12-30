#!/bin/bash
#
# Title:            Remove GarageBand and iMovie (Audit)
# Description:      Fails when GarageBand, its sound library or iMovie is present
#                   on a Mac that doesn't need them (several GB of disk space).
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    None. Keep the target list identical in remediation.sh.
# Suggested run:    Daily.
# Requirements:     macOS 11+.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/remove-garageband-imovie.sh (check step)
#

targets=(
    "/Applications/GarageBand.app"
    "/Library/Application Support/GarageBand"
    "/Library/Application Support/Logic"
    "/Applications/iMovie.app"
)

found=()
for target in "${targets[@]}"; do
    [[ -e "$target" ]] && found+=("$target")
done

if (( ${#found[@]} > 0 )); then
    echo "FAIL: present: ${found[*]}"
    exit 1
fi

echo "PASS: GarageBand and iMovie are not installed."
exit 0
