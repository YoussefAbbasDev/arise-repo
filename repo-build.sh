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
# Only rebuild a package when its exact version is not in the repo yet.
# This keeps weekly CI runs fast and avoids re-committing large binaries
# (e.g. brave-bin) that did not change.
for d in pkgbuilds/*/; do
    name=$(basename "$d")
    pkgfile=$( cd "$REPO/$d" && makepkg --packagelist 2>/dev/null )
    pkgfile=${pkgfile%%$'\n'*}
    pkgfile=${pkgfile##*/}
    if [ -n "$pkgfile" ] && [ -f "$REPO/x86_64/$pkgfile" ]; then
        echo "-- $name (up to date: $pkgfile)"
        continue
    fi
    echo "-- $name"
    ( cd "$REPO/$d" && makepkg -f --noconfirm --nodeps >/dev/null )
done

mkdir -p x86_64
rm -f x86_64/arise-repo.db x86_64/arise-repo.files
rm -f x86_64/arise-repo.db.tar.zst x86_64/arise-repo.files.tar.zst x86_64/*.old
cp pkgbuilds/*/*.pkg.tar.zst x86_64/ 2>/dev/null || true
[ -d vendor ] && cp vendor/*.pkg.tar.zst x86_64/ 2>/dev/null || true

# Drop packages that are no longer produced (old versions, debug packages).
declare -A KEEP=() NAMES=()
for d in pkgbuilds/*/; do
    while IFS= read -r f; do
        [ -n "$f" ] && KEEP["${f##*/}"]=1
    done < <( cd "$d" && makepkg --packagelist 2>/dev/null || true )
    while IFS= read -r n; do
        [ -n "$n" ] && NAMES["$n"]=1
    done < <( cd "$d" && makepkg --printsrcinfo 2>/dev/null | sed -n 's/^[[:space:]]*pkgname = //p' )
done
for f in vendor/*.pkg.tar.zst; do
    if [ -e "$f" ]; then KEEP["${f##*/}"]=1; fi
done
for f in x86_64/*.pkg.tar.zst; do
    b=${f##*/}
    if [ -n "${KEEP[$b]:-}" ]; then continue; fi
    stale=0
    if [[ "$b" == *-debug-* ]]; then
        stale=1
    else
        for n in "${!NAMES[@]}"; do
            if [[ "$b" == "$n"-* ]]; then stale=1; break; fi
        done
    fi
    if [ "$stale" -eq 1 ]; then
        echo "   prune $b"
        rm -f "$f" "$f.sig"
    fi
done
# signatures whose package is gone
for s in x86_64/*.pkg.tar.zst.sig; do
    [ -e "$s" ] || continue
    [ -f "${s%.sig}" ] || { echo "   prune ${s##*/}"; rm -f "$s"; }
done
unset KEEP NAMES

echo "== signing =="
# SIGN_KEY points at an armored private key file (CI secret). Without it the
# repository is still buildable, just unsigned.
SIGN_KEY="${SIGN_KEY:-}"
KEYID=""
if [ -n "$SIGN_KEY" ] && [ -f "$SIGN_KEY" ]; then
    export GNUPGHOME="${GNUPGHOME_CI:-$HOME/.gnupg-arise}"
    mkdir -p "$GNUPGHOME"
    chmod 700 "$GNUPGHOME"
    gpg --batch --import "$SIGN_KEY" >/dev/null 2>&1
    KEYID=$(gpg --list-secret-keys --with-colons | awk -F: '/^fpr/ {print $10; exit}')
    [ -n "$KEYID" ] || { echo "!! key import failed" >&2; exit 1; }
    echo "   key $KEYID"
    for f in x86_64/*.pkg.tar.zst; do
        if [ ! -f "$f.sig" ] || [ "$f" -nt "$f.sig" ]; then
            gpg --batch --yes --detach-sign -u "$KEYID" "$f"
            echo "   signed ${f##*/}"
        fi
    done
    # drop armored leftovers from older runs; pacman only looks for .sig
    rm -f x86_64/*.pkg.tar.zst.asc
    gpg --batch --yes --armor --export "$KEYID" > x86_64/arise-repo.gpg
    ( cd x86_64 && repo-add -q -s -k "$KEYID" arise-repo.db.tar.zst ./*.pkg.tar.zst >/dev/null )
else
    echo "   (SIGN_KEY not set, database left unsigned)"
    ( cd x86_64 && repo-add -q arise-repo.db.tar.zst ./*.pkg.tar.zst >/dev/null )
fi

cp --remove-destination x86_64/arise-repo.db.tar.zst x86_64/arise-repo.db
cp --remove-destination x86_64/arise-repo.files.tar.zst x86_64/arise-repo.files
if [ -f x86_64/arise-repo.db.tar.zst.sig ]; then
    cp --remove-destination x86_64/arise-repo.db.tar.zst.sig x86_64/arise-repo.db.sig
fi
if [ -f x86_64/arise-repo.files.tar.zst.sig ]; then
    cp --remove-destination x86_64/arise-repo.files.tar.zst.sig x86_64/arise-repo.files.sig
fi

if [ -d /opt ] && [ -w /opt ]; then
    ln -sfn "$REPO/x86_64" /opt/arise-repo 2>/dev/null || true
fi
if [ -d "$PROFILE/airootfs" ]; then
    rm -rf "$PROFILE/airootfs/opt/arise-repo"
    mkdir -p "$PROFILE/airootfs/opt/arise-repo"
    cp x86_64/*.pkg.tar.zst x86_64/*.sig x86_64/arise-repo.db* x86_64/arise-repo.files* "$PROFILE/airootfs/opt/arise-repo/" 2>/dev/null || true
fi

echo "== repo contents =="
ls -lh x86_64/*.pkg.tar.zst
