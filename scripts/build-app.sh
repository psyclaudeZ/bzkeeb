#!/bin/zsh

set -euo pipefail

repo_root="${0:A:h:h}"
build_root="$repo_root/.build"
app_root="$repo_root/dist/bzkeeb.app"

cd "$repo_root"

configuration=debug
if [[ $# -eq 1 && "$1" == --release ]]; then
    configuration=release
elif [[ $# -ne 0 ]]; then
    echo "Usage: $0 [--release]" >&2
    exit 1
fi

if pgrep -ix bzkeeb >/dev/null 2>&1; then
    echo "bzkeeb is running. Quit it before rebuilding so macOS does not see an invalid in-place code signature." >&2
    exit 1
else
    process_status=$?
    if [ "$process_status" -ne 1 ]; then
        echo "Cannot check whether bzkeeb is running; refusing to replace its signed bundle." >&2
        exit 1
    fi
fi

# Resolve exactly one persistent identity before building or touching the installed app.
# Ad-hoc signatures bind Accessibility grants to a different cdhash on every build.
requested_identity="${BZKEEB_SIGNING_IDENTITY:-bzkeeb Local Development}"
if ! signing_hash="$(security find-identity -v -p codesigning | awk -F '"' -v requested="$requested_identity" '
    /[0-9]+\)/ {
        hash = $1
        sub(/^[[:space:]]*[0-9]+\)[[:space:]]*/, "", hash)
        sub(/[[:space:]]*$/, "", hash)
        if ($2 == requested || hash == requested) { matches++; selected = hash }
    }
    END { if (matches == 1) print selected; else exit 1 }
')"; then
    echo "A unique persistent signing identity is required: $requested_identity" >&2
    echo "Restore bzkeeb Local Development in Keychain, or set BZKEEB_SIGNING_IDENTITY. Ad-hoc signing is not allowed." >&2
    exit 1
fi

export CLANG_MODULE_CACHE_PATH="$build_root/clang-module-cache"
export SWIFTPM_MODULECACHE_OVERRIDE="$build_root/swift-module-cache"

swift build -c "$configuration" --disable-sandbox

# A case-only path change does not rename an existing bundle on macOS.
# Move through a temporary directory to preserve the lowercase spelling.
old_app_root="$repo_root/dist/BzKeeb.app"
if [ -d "$old_app_root" ]; then
    if [ -e "$app_root" ] && ! [ "$old_app_root" -ef "$app_root" ]; then
        echo "Both BzKeeb.app and bzkeeb.app exist; resolve the duplicate bundles before rebuilding." >&2
        exit 1
    fi
    staging_root="$(mktemp -d "$repo_root/dist/.bzkeeb-rename.XXXXXX")"
    mv "$old_app_root" "$staging_root/bzkeeb.app"
    mv "$staging_root/bzkeeb.app" "$app_root"
    rmdir "$staging_root"
fi

mkdir -p "$app_root/Contents/MacOS"
cp "$repo_root/Support/Info.plist" "$app_root/Contents/Info.plist"
# Rename the prior mixed-case executable through a temporary name on
# case-insensitive filesystems so the bundle records the lowercase name.
old_executable="$app_root/Contents/MacOS/BzKeeb"
staged_executable="$app_root/Contents/MacOS/.bzkeeb-old"
if [ -e "$old_executable" ]; then
    mv "$old_executable" "$staged_executable"
fi
cp "$build_root/$configuration/bzkeeb" "$app_root/Contents/MacOS/bzkeeb"
rm -f "$staged_executable"

codesign --force --sign "$signing_hash" --timestamp=none "$app_root"
codesign --verify --deep --strict --verbose=2 "$app_root"
codesign --display --verbose=2 -r- "$app_root"

echo "$app_root"
