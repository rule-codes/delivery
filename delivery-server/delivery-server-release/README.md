# delivery-server-release

The release of delivery-server: `Delivery Server Release` holds its values (`Release.Server.delivery`, the
check of its image and its Clever Cloud application `Release.Server.Host.Clever.deliveryProduction`), and `delivery-server-release` releases with them through rule-codes/release. Release with
`lockf -k /tmp/swift-release.lock swift run --package-path delivery-server-release` from the server's folder.

It is a package of its own so that starting a release resolves only rule-codes/release. The server's package pins
the revisions of the last release, and SwiftPM checks a requested trait against those revisions before it fetches
newer ones; a tool inside the server's package could not start once a dependency renamed a trait. The release itself
resolves the server afresh in its own clone. This package keeps no resolution in git, and the command updates itself
before every run: when rule-codes/release moved, it builds itself again, so it always runs the latest main of
rule-codes/release.

The health address in `Release.Server.delivery` is a placeholder until the host has a name; the server's README
lists what must exist before the first release.
