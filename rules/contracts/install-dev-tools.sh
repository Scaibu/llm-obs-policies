#!/usr/bin/env bash
# Installs ast-grep, golangci-lint, semgrep, oasdiff, squawk, gopls, yq, ripgrep, fd and
# universal-ctags for ALL users (Linux with apt, or macOS with brew).
# Needs: Go 1.21+ and Python 3. Run as your normal user; it asks for sudo. Re-run to upgrade.
set -euo pipefail
umask 022

BIN=/usr/local/bin
VENV=/opt/dev-tools-venv

for cmd in go python3 sudo; do
  command -v "$cmd" >/dev/null || { echo "Missing '$cmd'. Install it, then re-run." >&2; exit 1; }
done

sudo mkdir -p "$BIN"
if command -v apt-get >/dev/null; then
  sudo apt-get install -y python3-venv ripgrep fd-find universal-ctags
  sudo ln -sf "$(command -v fdfind)" "$BIN/fd"
elif command -v brew >/dev/null; then
  brew install ripgrep fd universal-ctags
else
  echo "No apt-get or brew: install ripgrep, fd and universal-ctags yourself." >&2
fi

# Python packages in one root-owned venv. ast-grep and squawk ship native binaries here, so no Node is needed.
sudo sh -c "umask 022 && python3 -m venv '$VENV' && '$VENV/bin/pip' install --quiet --upgrade semgrep ast-grep-cli squawk-cli"
for tool in semgrep ast-grep squawk; do
  sudo ln -sf "$VENV/bin/$tool" "$BIN/$tool"
done

# Build as the current user, then copy, so root never runs the Go build.
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
for pkg in \
  github.com/golangci/golangci-lint/v2/cmd/golangci-lint \
  github.com/oasdiff/oasdiff \
  golang.org/x/tools/gopls \
  github.com/mikefarah/yq/v4; do
  # GOTOOLCHAIN=auto lets an older Go download the version these tools require.
  GOBIN="$build" GOTOOLCHAIN=auto go install "$pkg@latest"
done
sudo install -m 755 "$build"/* "$BIN/"

# Check the global copies, not any older per-user copy earlier on PATH.
failed=0
for tool in ast-grep golangci-lint semgrep oasdiff squawk gopls yq rg fd ctags; do
  path="$BIN/$tool"
  [ -x "$path" ] || path=$(PATH=/usr/bin:/bin command -v "$tool" || echo "$path")
  flag=--version
  [ "$tool" = gopls ] && flag=version
  if version=$("$path" "$flag" 2>&1); then
    echo "OK   $path: ${version%%$'\n'*}"
  else
    echo "FAIL $tool" >&2
    failed=1
  fi
done
exit "$failed"
