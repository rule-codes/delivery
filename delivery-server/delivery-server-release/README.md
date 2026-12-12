# delivery-server-release

The release of delivery-server: `Delivery Server Release` holds its values (`Release.Server.delivery` and the
check of its image), and `delivery-server-release` releases with them through rule-codes/release. Run it with
`../release.sh`.

It is a package of its own so that starting a release resolves only rule-codes/release. The server's package pins
the revisions of the last release, and SwiftPM checks a requested trait against those revisions before it fetches
newer ones; a tool inside the server's package could not start once a dependency renamed a trait. The release itself
resolves the server afresh in its own clone. `release.sh` removes this package's resolution before every run, so it
always starts from the latest main of rule-codes/release.

The health address in `Release.Server.delivery` is a placeholder until the host has a name; the server's README
lists what must exist before the first release.
