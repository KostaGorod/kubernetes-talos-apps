#!/usr/bin/env bash
set -euo pipefail

version=1.5.32
case "$RUNNER_ARCH" in
    X64) arch=x64; digest=3b11499084756e89ac34f392c47b457d25848546fef829a481e4de87ba782240 ;;
    ARM64) arch=arm64; digest=c2e5c7d24ba1f80652a8e92791a51117d98ed04d764643bf5d12acc506f6df9d ;;
    *) echo "Unsupported Safe Chain architecture: $RUNNER_ARCH" >&2; exit 1 ;;
esac

root=$(mktemp -d "$RUNNER_TEMP/safe-chain.XXXXXXXX")
mkdir "$root/bin"
binary="$root/bin/safe-chain"
curl -fsSL --proto '=https' --retry 3 --max-time 120 -o "$binary" \
    "https://github.com/AikidoSec/safe-chain/releases/download/$version/safe-chain-linuxstatic-$arch"
echo "$digest  $binary" | sha256sum -c -
chmod 700 "$binary"
"$binary" setup-ci

# Only intercept the managers this job uses.
for shim in "$root"/shims/*; do
    if [[ " $* " != *" ${shim##*/} "* ]]; then rm "$shim"; fi
done
export PATH="$root/shims:$root/bin:$PATH"
for manager in "$@"; do
    test "$(command -v "$manager")" = "$root/shims/$manager"
    "$manager" safe-chain-verify
done
