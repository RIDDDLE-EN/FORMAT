# Debian package notes

The `.deb` package is assembled by `scripts/build-deb.sh`. The script invokes the same `scripts/install.sh` used for local-prefix installs, but stages files under a temporary `DESTDIR`. The package metadata is added to `DEBIAN/control`, and `dpkg-deb --build --root-owner-group` creates an architecture-independent package.

This keeps the install layout in one place. To change an installed path, update `scripts/install.sh`, then rebuild and test the `.deb`.
