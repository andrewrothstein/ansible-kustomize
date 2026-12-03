#!/usr/bin/env sh
set -e
APP=kustomize
MIRROR=https://github.com/kubernetes-sigs/${APP}/releases/download
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT INT TERM

dl() {
    ver=$1
    lchecksums=$2
    os=$3
    arch=$4
    archive_type=${5:-tar.gz}
    platform="${os}_${arch}"
    file="${APP}_${ver}_${platform}.${archive_type}"
    url="$MIRROR/${APP}%2F$ver/$file"
    sum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$lchecksums")
    if ! printf '%s\n' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        echo "ERROR: no valid sha256 for $file in checksums.txt of $ver" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    ver=$1
    url="$MIRROR/${APP}%2F$ver/checksums.txt"
    lchecksums="$DIR/${APP}_${ver}_checksums.txt"
    curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$url"

    printf "  # %s\n" "$url"
    printf "  %s:\n" "$ver"

    dl "$ver" "$lchecksums" darwin amd64
    dl "$ver" "$lchecksums" darwin arm64
    dl "$ver" "$lchecksums" linux amd64
    dl "$ver" "$lchecksums" linux arm64
    dl "$ver" "$lchecksums" linux ppc64le
    dl "$ver" "$lchecksums" linux s390x
}

# available versions:
# gh release list -R kubernetes-sigs/kustomize --exclude-pre-releases --json tagName -q '.[].tagName' | grep '^kustomize/'
for v in "${@:-v5.8.3}"; do
    dl_ver "$v"
done
