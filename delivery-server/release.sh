#!/bin/sh
# Releases the delivery server through rule-codes/release, with the values in delivery-server-release.
# That package's resolution is never kept: SwiftPM checks it before it fetches, so a trait or product renamed since
# would stop the release before it starts. Resolving afresh gives the latest main of rule-codes/release every time.
cd "$(dirname "$0")/delivery-server-release"
rm -f Package.resolved .build/workspace-state.json
exec swift run delivery-server-release "$@"
