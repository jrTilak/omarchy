#!/bin/bash

set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export TARGET_ROOT="$scratch/target root"
mkdir -p "$TARGET_ROOT/etc/omarchy"

# The platform is pinned, so no test reads the host's hardware: x86 unless a
# test says otherwise.
mkdir -p "$scratch/bin"
printf '#!/bin/bash\necho "${REGION_TEST_PLATFORM:-x86}"\n' > "$scratch/bin/omarchy-hw-platform"
chmod +x "$scratch/bin/omarchy-hw-platform"
export PATH="$scratch/bin:$PATH"
fixture_root() {
  mkdir -p "$1/install/helpers"
  cp "$ROOT/install/helpers/pacman.sh" "$1/install/helpers/"
}
export OMARCHY_PATH="$scratch/root"
fixture_root "$OMARCHY_PATH"
cp -a "$ROOT/default" "$OMARCHY_PATH/"

apply() { "$ROOT/bin/omarchy-apply-pacman" "$1" "$TARGET_ROOT"; }

for channel in stable rc edge; do
  apply "$channel"
  cmp "$ROOT/default/pacman/pacman-$channel.conf" "$TARGET_ROOT/etc/pacman.conf"
  cmp "$ROOT/default/pacman/mirrorlist-$channel" "$TARGET_ROOT/etc/pacman.d/mirrorlist"
done
pass "missing region preserves all global channel templates byte for byte"

chmod 600 "$TARGET_ROOT/etc/pacman.conf"
apply stable
[[ $(stat -c %a "$TARGET_ROOT/etc/pacman.conf") == 600 ]] || fail "refresh keeps a customized pacman.conf mode"
chmod 644 "$TARGET_ROOT/etc/pacman.conf"
pass "refresh keeps existing config file modes"

# Old region markers no longer select a mirror profile. Verify real rendered
# output and repeat application for every supported platform and channel.
printf 'cn\n' > "$TARGET_ROOT/etc/omarchy/region"
for platform in x86 aarch64 aarch64-apple aarch64-qualcomm aarch64-n1x aarch64-gb10; do
  case "$platform" in
    x86) dir="" ;;
    aarch64-apple) dir=/aarch64-apple ;;
    *) dir=/aarch64 ;;
  esac
  templates="$ROOT/default/pacman$dir"
  for channel in stable rc edge; do
    if [[ -f $templates/pacman-$channel.conf ]]; then
      REGION_TEST_PLATFORM=$platform apply "$channel"
      cmp "$templates/pacman-$channel.conf" "$TARGET_ROOT/etc/pacman.conf"
      cmp "$templates/mirrorlist-$channel" "$TARGET_ROOT/etc/pacman.d/mirrorlist"
      REGION_TEST_PLATFORM=$platform apply "$channel"
      cmp "$TARGET_ROOT/etc/pacman.conf.bak" "$TARGET_ROOT/etc/pacman.conf"
      cmp "$TARGET_ROOT/etc/pacman.d/mirrorlist.bak" "$TARGET_ROOT/etc/pacman.d/mirrorlist"
    elif REGION_TEST_PLATFORM=$platform apply "$channel" > "$scratch/error" 2>&1; then
      fail "$platform accepted a channel without templates"
    fi
  done
done
pass "legacy regional installs use global mirrors on every platform and repeat safely"

cp "$TARGET_ROOT/etc/pacman.conf" "$scratch/before.conf"
cp "$TARGET_ROOT/etc/pacman.d/mirrorlist" "$scratch/before.mirrors"
mkdir -p "$scratch/rendered"
"$ROOT/bin/omarchy-apply-pacman" --render rc "$scratch/rendered" "$TARGET_ROOT"
cmp "$ROOT/default/pacman/pacman-rc.conf" "$scratch/rendered/pacman.conf"
cmp "$ROOT/default/pacman/mirrorlist-rc" "$scratch/rendered/mirrorlist"
cmp "$scratch/before.conf" "$TARGET_ROOT/etc/pacman.conf"
cmp "$scratch/before.mirrors" "$TARGET_ROOT/etc/pacman.d/mirrorlist"
pass "render produces global files without changing the target"

if apply dev > "$scratch/error" 2>&1; then
  fail "an invalid channel was accepted"
fi
cmp "$scratch/before.conf" "$TARGET_ROOT/etc/pacman.conf"
cmp "$scratch/before.mirrors" "$TARGET_ROOT/etc/pacman.d/mirrorlist"
pass "an invalid channel leaves both target files untouched"
