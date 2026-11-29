#!/usr/bin/env bash
# GitHub's latest endpoint excludes drafts and prereleases.
install_github() (
    local repo=$1 pattern=$2 binary=$3 goarch=amd64 microarch=64 dufarch=x86_64 releasearch=x86_64 dir json asset url name digest checksum member
    if [[ $ARCH == aarch64 ]]; then goarch=arm64; microarch=-arm64; dufarch=arm64; releasearch=arm64; fi
    pattern=${pattern//\{arch\}/$ARCH}; pattern=${pattern//\{goarch\}/$goarch}
    pattern=${pattern//\{releasearch\}/$releasearch}; pattern=${pattern//\{microarch\}/$microarch}; pattern=${pattern//\{dufarch\}/$dufarch}
    ensure_command curl || return 1
    ensure_command jq || return 1
    ensure_command tar || return 1
    ensure_command sha256sum coreutils || return 1
    dir=$(mktemp -d) || return 1; trap 'rm -rf -- "$dir"' EXIT
    json=$dir/release.json
    if ! curl -fsSL --retry 3 "https://api.github.com/repos/$repo/releases/latest" -o "$json"; then
        error "No stable release available for $repo (or GitHub is unreachable)."; return 1
    fi
    if ! jq -e '(.draft | not) and (.prerelease | not) and ((.tag_name | ascii_downcase | test("(^|[-._])(alpha|beta|rc|pre)([-._0-9]|$)")) | not)' "$json" >/dev/null; then
        error "No stable release available for $repo."; return 1
    fi
    asset=$(jq -ce --arg pattern "^${pattern}$" '[.assets[] | select(.name | test($pattern))] | if length == 1 then .[0] else empty end' "$json") || {
        error "No unique release asset for $repo ($ARCH)."; return 1;
    }
    url=$(jq -r .browser_download_url <<<"$asset") || return 1
    name=$(jq -r .name <<<"$asset") || return 1
    digest=$(jq -r '.digest // empty' <<<"$asset") || return 1
    [[ $url == https://github.com/* ]] || { error 'Invalid release asset URL.'; return 1; }
    curl -fsSL --retry 3 "$url" -o "$dir/$name" || return 1
    checksum=$(jq -r '[.assets[] | select(.name == "checksums.txt" or .name == "SHA256SUMS")] | .[0].browser_download_url // empty' "$json") || return 1
    if [[ -n $checksum ]]; then
        [[ $checksum == https://github.com/* ]] || { error 'Invalid checksum URL.'; return 1; }
        curl -fsSL --retry 3 "$checksum" -o "$dir/checksums" || return 1
        digest=$(awk -v n="$name" '{f=$2; sub(/^\*/, "", f); if (f == n) print "sha256:" $1}' "$dir/checksums") || return 1
        [[ $digest =~ ^sha256:[[:xdigit:]]{64}$ ]] || { error "Missing checksum for $name"; return 1; }
    fi
    if [[ -n $digest ]]; then
        [[ $digest =~ ^sha256:[[:xdigit:]]{64}$ ]] || { error "Invalid checksum for $name"; return 1; }
        printf '%s  %s\n' "${digest#sha256:}" "$dir/$name" | sha256sum -c - || return 1
    else printf 'No publisher checksum available for %s.\n' "$name" >&2; fi
    mkdir "$dir/extracted" || return 1
    case $name in
        *.zip) ensure_command unzip || return 1; unzip -q "$dir/$name" -d "$dir/extracted" || return 1 ;;
        *.tar.xz) if [[ $OS == amzn ]]; then ensure_command xz || return 1; else ensure_command xz xz-utils || return 1; fi; tar -xJf "$dir/$name" -C "$dir/extracted" || return 1 ;;
        *.tar.gz|*.tgz) tar -xzf "$dir/$name" -C "$dir/extracted" || return 1 ;;
        *) cp "$dir/$name" "$dir/extracted/$binary" || return 1 ;;
    esac
    member=$(find "$dir/extracted" -type f -name "$binary" -print -quit) || return 1
    [[ -n $member ]] || { error "Binary $binary missing from $name"; return 1; }
    if [[ $binary == lazyredis ]]; then
        chmod +x "$member" || return 1
        "$member" --version >/dev/null || { error 'lazyredis cannot run on this system; check its required libraries.'; return 1; }
    fi
    if [[ $binary == hx ]]; then
        [[ -d ${member%/*}/runtime ]] || { error 'Helix runtime missing.'; return 1; }
        as_root install -d -m 0755 /usr/local/lib/helix/runtime || return 1
        as_root cp -R "${member%/*}/runtime/." /usr/local/lib/helix/runtime/ || return 1
        as_root install -m 0755 "$member" /usr/local/lib/helix/hx || return 1
        # shellcheck disable=SC2016
        printf '#!/bin/sh\nexport HELIX_RUNTIME="${HELIX_RUNTIME:-/usr/local/lib/helix/runtime}"\nexec /usr/local/lib/helix/hx "$@"\n' > "$dir/hx" || return 1
        as_root install -m 0755 "$dir/hx" /usr/local/bin/hx
    elif [[ $binary == docker-compose ]]; then
        as_root install -d -m 0755 /usr/local/lib/docker/cli-plugins || return 1
        as_root install -m 0755 "$member" /usr/local/lib/docker/cli-plugins/docker-compose
    else
        as_root install -m 0755 "$member" "/usr/local/bin/$binary" || return 1
        if [[ $binary == yazi && -f ${member%/*}/ya ]]; then as_root install -m 0755 "${member%/*}/ya" /usr/local/bin/ya; fi
    fi
)
