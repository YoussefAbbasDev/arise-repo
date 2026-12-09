#!/bin/bash
# Build the [arise] package repository.
# Works both on the build machine and in CI.
set -euo pipefail
REPO="$(cd "$(dirname "$0")" && pwd)"
PROFILE="${PROFILE:-/home/eljo/arise-live}"
cd "$REPO"

echo "== skel tarball =="
if [ -d "$PROFILE/airootfs/etc/skel" ]; then
    find "$PROFILE/airootfs/etc/skel" -type s -delete 2>/dev/null || true
    tar -czf "$REPO/pkgbuilds/arise-branding/skel.tar.gz" -C "$PROFILE/airootfs/etc/skel" .
else
    echo "   (profile not found, using existing skel.tar.gz)"
fi

echo "== building packages =="
for d in pkgbuilds/*/; do
    name=$(basename "$d")
    echo "-- $name"
    ( cd "$REPO/$d" && makepkg -f --noconfirm --nodeps >/dev/null )
done

mkdir -p x86_64
rm -f x86_64/*.pkg.tar.zst x86_64/arise-repo.db x86_64/arise-repo.files
rm -f x86_64/arise-repo.db.tar.zst x86_64/arise-repo.files.tar.zst x86_64/*.old
cp pkgbuilds/*/*.pkg.tar.zst x86_64/
[ -d vendor ] && cp vendor/*.pkg.tar.zst x86_64/ 2>/dev/null || true

( cd x86_64 && repo-add -q arise-repo.db.tar.zst ./*.pkg.tar.zst >/dev/null )
cp --remove-destination x86_64/arise-repo.db.tar.zst x86_64/arise-repo.db
cp --remove-destination x86_64/arise-repo.files.tar.zst x86_64/arise-repo.files

if [ -d /opt ] && [ -w /opt ]; then
    ln -sfn "$REPO/x86_64" /opt/arise-repo 2>/dev/null || true
fi
if [ -d "$PROFILE/airootfs" ]; then
    rm -rf "$PROFILE/airootfs/opt/arise-repo"
    mkdir -p "$PROFILE/airootfs/opt/arise-repo"
    cp x86_64/*.pkg.tar.zst x86_64/arise-repo.db* x86_64/arise-repo.files* "$PROFILE/airootfs/opt/arise-repo/" 2>/dev/null || true
fi

echo "== repo contents =="
ls -lh x86_64/*.pkg.tar.zst
