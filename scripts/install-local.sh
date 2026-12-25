#!/bin/bash

set -euo pipefail

app_name="iSnap"
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
built_app="$repo_root/.build/local/iSnap.app"
installed_app="/Applications/iSnap.app"
bundle_id="com.mohmedvaid.iSnap"
use_current_checkout=false

fail() {
    printf '\n%s\n' "iSnap install stopped: $1" >&2
    exit 1
}

if [[ "${1:-}" == "--current" && $# -eq 1 ]]; then
    use_current_checkout=true
elif [[ $# -gt 0 ]]; then
    fail "unknown option. Use --current to install this checkout without updating main."
fi

if [[ "$(uname -s)" != "Darwin" ]]; then
    fail "this installer must run on macOS."
fi

xcrun --find swiftc >/dev/null 2>&1 || fail "Apple's Command Line Tools are not installed. Run: xcode-select --install"

cd "$repo_root"

if [[ "$use_current_checkout" == false && "${ISNAP_INSTALL_UPDATE_COMPLETE:-false}" != "true" ]]; then
    command -v git >/dev/null 2>&1 || fail "Git is not installed."
    if ! git diff --quiet || ! git diff --cached --quiet; then
        fail "you have tracked changes. Commit or stash them, or use --current to install them."
    fi

    printf '%s\n' "Updating main..."
    git fetch origin --prune
    if [[ "$(git branch --show-current)" != "main" ]]; then
        git switch main
    fi
    git pull --ff-only origin main

    # Restart from the newly pulled copy so this run always uses the latest installer.
    export ISNAP_INSTALL_UPDATE_COMPLETE=true
    exec "$repo_root/scripts/install-local.sh"
fi

signing_identity="$("$repo_root/scripts/signing-identity.sh")" || fail "the signing certificate is not available."

printf '\n%s\n' "Building and signing iSnap. The first build takes a minute or two. If macOS asks to use the signing key, enter your Mac password and choose Always Allow."
"$repo_root/scripts/build-app.sh" "$built_app" "$signing_identity" || fail "the app could not be built and signed."

staging_dir="$(mktemp -d "${TMPDIR:-/tmp}/isnap-install.XXXXXX")"
staged_app="$staging_dir/iSnap.app"
previous_app="$staging_dir/iSnap.previous.app"

cleanup() {
    rm -rf "$staging_dir"
}
trap cleanup EXIT

ditto "$built_app" "$staged_app"

if pgrep -x "$app_name" >/dev/null 2>&1; then
    printf '\n%s\n' "Quitting running iSnap copies..."
    pkill -TERM -x "$app_name"
    for _ in {1..30}; do
        if ! pgrep -x "$app_name" >/dev/null 2>&1; then
            break
        fi
        sleep 0.1
    done
fi

if pgrep -x "$app_name" >/dev/null 2>&1; then
    fail "iSnap did not quit. Quit it from the menu bar or Xcode, then run this installer again."
fi

# A permission granted to a build with a different signature looks on in Settings but
# does not work, so clear it. Builds signed with the same certificate keep theirs.
keeps_permission=false
if codesign --verify -R="identifier \"$bundle_id\" and certificate leaf = H\"$signing_identity\"" "$installed_app" 2>/dev/null; then
    keeps_permission=true
fi

had_previous=false
if [[ -e "$installed_app" ]]; then
    mv "$installed_app" "$previous_app" || fail "the existing app could not be moved. Check your Applications permissions."
    had_previous=true
fi

if ! mv "$staged_app" "$installed_app"; then
    if [[ "$had_previous" == true ]]; then
        mv "$previous_app" "$installed_app"
    fi
    fail "the new app could not be installed in Applications."
fi

rm -rf "$previous_app"

# Build folders can hold other copies with the same bundle ID, including ones from older
# installers. Unregister them so macOS only connects the permission to the installed app.
lsregister="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
for build_copy in "$built_app" "$repo_root"/.build/Build/Products/{Debug,Release}/iSnap.app; do
    "$lsregister" -u "$build_copy" >/dev/null 2>&1 || true
done

if [[ "$keeps_permission" == false ]]; then
    # This fails harmlessly when macOS has no record of iSnap yet.
    tccutil reset ScreenCapture "$bundle_id" >/dev/null 2>&1 || true
fi

printf '\n%s\n' "Launching /Applications/iSnap.app..."
open "$installed_app"

for _ in {1..30}; do
    if pgrep -x "$app_name" >/dev/null 2>&1; then
        printf '\n%s\n' "Done — iSnap is installed and running."
        if [[ "$keeps_permission" == false ]]; then
            printf '%s\n' "Turn on iSnap under Screen Recording when asked, then choose Quit & Reopen."
        fi
        exit 0
    fi
    sleep 0.1
done

fail "the app was installed but did not remain running. Open /Applications/iSnap.app manually and check macOS security prompts."
