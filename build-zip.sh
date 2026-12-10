#!/usr/bin/env bash
# Build a deployable zip of this module.
#
# Usage (from Git Bash, in the repo folder):
#   ./build-zip.sh 2.7.0.c.01
#
# Produces build/CDASH-CSVImportPlus_v<version>.zip containing a single
# top-level CSVImport/ folder (Omeka takes the module name from that folder),
# and copies the zip to ../releases/.
#
# Contents: the committed files at HEAD (git archive, honouring the
# export-ignore rules in .gitattributes) plus the local vendor/ folder, which
# is git-ignored. Build vendor/ first with: composer install --no-dev
set -euo pipefail

version="${1:-}"
if [ -z "$version" ]; then
    echo "Usage: $0 <version>   e.g. $0 2.7.0.c.01" >&2
    exit 1
fi

cd "$(dirname "$0")"

if [ -n "$(git status --porcelain)" ]; then
    echo "Uncommitted changes: commit them first (the zip is built from HEAD)." >&2
    git status --short >&2
    exit 1
fi

if [ ! -f vendor/autoload.php ]; then
    echo "vendor/ is missing: run 'composer install --no-dev' first." >&2
    exit 1
fi

ini_version=$(sed -n 's/^version *= *"\(.*\)"/\1/p' config/module.ini)
case "$version" in
    "$ini_version"|"$ini_version".*) ;;
    *) echo "Warning: config/module.ini says version $ini_version, zip will say $version." >&2 ;;
esac

zip="CDASH-CSVImportPlus_v${version}.zip"

rm -rf build
mkdir build
git archive --format=tar --prefix=CSVImport/ HEAD | tar -x -C build
cp -r vendor build/CSVImport/

# Windows' own tar.exe can write real zip files; Git Bash's tar cannot.
(cd build && /c/Windows/System32/tar.exe -a -cf "$zip" CSVImport)
rm -rf build/CSVImport

mkdir -p ../releases
cp "build/$zip" ../releases/

echo "Built from $(git rev-parse --short HEAD) ($(git describe --tags --always)):"
echo "  build/$zip"
echo "  ../releases/$zip"
