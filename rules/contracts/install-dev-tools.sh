#!/usr/bin/env bash
# Installs and pins all required repo + Targeted Change (Part XIII Groups A & B) dev tools
# globally into /usr/local/bin for ALL users (Linux with apt, or macOS with brew).
# Needs: Go 1.26+ (or GOTOOLCHAIN=auto), Python 3.10+, curl, tar, and sudo. Re-run to verify/sync.
set -euo pipefail
umask 022

BIN=/usr/local/bin
VENV=/opt/dev-tools-venv
NODE_ROOT=/opt/dev-tools-node

# Pinned versions (TC-243)
NODE_VER=v22.24.0

SEMGREP_VER=1.190.0
AST_GREP_VER=0.51.4
SQUAWK_VER=2.77.0
CHARSET_NORMALIZER_VER=3.5.3
TREE_SITTER_PY_VER=0.26.1
TREE_SITTER_PYTHON_VER=0.25.0

GOLANGCI_LINT_VER=v2.16.0
OASDIFF_VER=v1.46.0
GOPLS_VER=v0.25.0
YQ_VER=v4.55.1
OAPI_CODEGEN_VER=v2.9.0
CONTROLLER_GEN_VER=v0.23.0
SCIP_GO_VER=v0.2.10
ZOEKT_VER=v0.0.0-20261221125438-5405482efa87
DASEL_VER=v2.8.1
GITLEAKS_VER=v8.30.1

SCIP_TS_VER=0.6.2
TS_LS_VER=6.1.0
TYPESCRIPT_VER=7.1.2
TS_MORPH_VER=29.1.1
JSCODESHIFT_VER=17.4.1
TREE_SITTER_CLI_VER=0.27.3

B3SUM_VER=1.8.9
DIFFT_VER=0.72.0
DELTA_VER=0.25.0
HYPERFINE_VER=v2.0.0

for cmd in go python3 curl tar sudo; do
  command -v "$cmd" >/dev/null || { echo "Missing '$cmd'. Install it, then re-run." >&2; exit 1; }
done

sha256_check() {
  local file=$1 expected=$2 actual
  if command -v sha256sum >/dev/null; then
    actual=$(sha256sum "$file" | awk '{print $1}')
  else
    actual=$(shasum -a 256 "$file" | awk '{print $1}')
  fi
  if [ "$actual" != "$expected" ]; then
    echo "SHA256 mismatch for $file: expected $expected, got $actual" >&2
    exit 1
  fi
}

fetch_verified() {
  local url=$1 expected=$2 dest=$3
  curl -fsSL "$url" -o "$dest"
  sha256_check "$dest" "$expected"
}

OS=$(uname -s)
ARCH=$(uname -m)

sudo mkdir -p "$BIN"
if [ "$OS" = "Linux" ] && command -v apt-get >/dev/null; then
  sudo apt-get update -qq
  sudo apt-get install -y python3-venv ripgrep fd-find universal-ctags jq file parallel xz-utils
  sudo ln -sf "$(command -v fdfind)" "$BIN/fd"
elif [ "$OS" = "Darwin" ] && command -v brew >/dev/null; then
  brew install ripgrep fd universal-ctags jq parallel b3sum difftastic git-delta hyperfine
else
  echo "Unsupported package manager: install ripgrep, fd, universal-ctags, jq, file, parallel yourself." >&2
fi

# 1. Python tools in one root-owned venv (TC-242, TC-243).
sudo sh -c "umask 022 && python3 -m venv '$VENV' && '$VENV/bin/pip' install --quiet --upgrade pip && '$VENV/bin/pip' install --quiet \
  'semgrep==$SEMGREP_VER' \
  'ast-grep-cli==$AST_GREP_VER' \
  'squawk-cli==$SQUAWK_VER' \
  'charset-normalizer==$CHARSET_NORMALIZER_VER' \
  'tree-sitter==$TREE_SITTER_PY_VER' \
  'tree-sitter-python==$TREE_SITTER_PYTHON_VER'"
for tool in semgrep ast-grep squawk normalizer; do
  sudo ln -sf "$VENV/bin/$tool" "$BIN/$tool"
done

# 2. Go tools built as the current user, then installed globally.
build=$(mktemp -d)
node_tmp=""
rel_tmp=""
cleanup() {
  rm -rf "$build"
  [ -n "$node_tmp" ] && rm -rf "$node_tmp"
  [ -n "$rel_tmp" ] && rm -rf "$rel_tmp"
}
trap cleanup EXIT
for pkg in \
  "github.com/golangci/golangci-lint/v2/cmd/golangci-lint@$GOLANGCI_LINT_VER" \
  "github.com/oasdiff/oasdiff@$OASDIFF_VER" \
  "golang.org/x/tools/gopls@$GOPLS_VER" \
  "github.com/mikefarah/yq/v4@$YQ_VER" \
  "github.com/oapi-codegen/oapi-codegen/v2/cmd/oapi-codegen@$OAPI_CODEGEN_VER" \
  "sigs.k8s.io/controller-tools/cmd/controller-gen@$CONTROLLER_GEN_VER" \
  "github.com/scip-code/scip-go/cmd/scip-go@$SCIP_GO_VER" \
  "github.com/sourcegraph/zoekt/cmd/zoekt@$ZOEKT_VER" \
  "github.com/sourcegraph/zoekt/cmd/zoekt-index@$ZOEKT_VER" \
  "github.com/tomwright/dasel/v2/cmd/dasel@$DASEL_VER" \
  "github.com/zricethezav/gitleaks/v8@$GITLEAKS_VER"; do
  # GOTOOLCHAIN=auto lets an older Go download the version these tools require.
  GOBIN="$build" GOTOOLCHAIN=auto go install "$pkg"
done
sudo install -m 755 "$build"/* "$BIN/"

# 3. Shared Node 22 LTS + pinned npm tools in /opt/dev-tools-node (globally readable, independent of /usr/bin/node).
node_url=""
node_sha=""
case "${OS}:${ARCH}" in
  Linux:x86_64)
    node_url="https://nodejs.org/dist/${NODE_VER}/node-${NODE_VER}-linux-x64.tar.xz"
    node_sha="d97f6cf3dcda8aac8401ffc168b0e6b6debb387a10816752e40e4bc88de33fa2"
    ;;
  Linux:aarch64)
    node_url="https://nodejs.org/dist/${NODE_VER}/node-${NODE_VER}-linux-arm64.tar.xz"
    node_sha="2c80687029b236cb3db838be270e061391b6cee0bf32ac9aa303a3f15c405152"
    ;;
  Darwin:x86_64)
    node_url="https://nodejs.org/dist/${NODE_VER}/node-${NODE_VER}-darwin-x64.tar.gz"
    node_sha="c31d8e8e0312aa534472f9bbc08745cc00df11ec32038a29a52c34a486478741"
    ;;
  Darwin:arm64)
    node_url="https://nodejs.org/dist/${NODE_VER}/node-${NODE_VER}-darwin-arm64.tar.gz"
    node_sha="3c50870c74752340f1413be9b5005f1b1d71dbbe8e1a890a9425568614a75b5b"
    ;;
  *)
    echo "Unsupported platform for Node runtime: ${OS}:${ARCH}" >&2
    exit 1
    ;;
esac

node_tmp=$(mktemp -d)
node_archive="$node_tmp/node.tar"
fetch_verified "$node_url" "$node_sha" "$node_archive"
sudo rm -rf "$NODE_ROOT"
sudo mkdir -p "$NODE_ROOT"
sudo tar -xf "$node_archive" -C "$NODE_ROOT" --strip-components=1
rm -rf "$node_tmp"

sudo env PATH="$NODE_ROOT/bin:$PATH" "$NODE_ROOT/bin/npm" install -g --prefix "$NODE_ROOT" --no-audit --no-fund \
  "@sourcegraph/scip-typescript@$SCIP_TS_VER" \
  "typescript-language-server@$TS_LS_VER" \
  "typescript@$TYPESCRIPT_VER" \
  "ts-morph@$TS_MORPH_VER" \
  "jscodeshift@$JSCODESHIFT_VER" \
  "tree-sitter-cli@$TREE_SITTER_CLI_VER"

for tool in scip-typescript typescript-language-server jscodeshift tree-sitter tsc tsserver; do
  sudo tee "$BIN/$tool" >/dev/null <<EOF
#!/usr/bin/env bash
export PATH="$NODE_ROOT/bin:\$PATH"
exec "$NODE_ROOT/bin/$tool" "\$@"
EOF
  sudo chmod 755 "$BIN/$tool"
done

# 4. Linux Group B release binaries (SHA256-verified per TC-243).
if [ "$OS" = "Linux" ]; then
  rel_tmp=$(mktemp -d)
  case "$ARCH" in
    x86_64)
      fetch_verified "https://github.com/BLAKE3-team/BLAKE3/releases/download/${B3SUM_VER}/b3sum_linux_x64_bin" \
        "485254ddd11d29ec6c395f71e022f4a481e73868f531accb5f92391994503305" "$rel_tmp/b3sum"
      sudo install -m 755 "$rel_tmp/b3sum" "$BIN/b3sum"

      fetch_verified "https://github.com/Wilfred/difftastic/releases/download/${DIFFT_VER}/difft-${DIFFT_VER}-x86_64-unknown-linux-gnu.tar.gz" \
        "33ea1f003081e9f2422299a434e6040c89085bd9f102b08f3fe30393720d5d4a" "$rel_tmp/difft.tar.gz"
      tar -xzf "$rel_tmp/difft.tar.gz" -C "$rel_tmp"
      sudo install -m 755 "$rel_tmp/difft" "$BIN/difft"

      fetch_verified "https://github.com/dandavison/delta/releases/download/${DELTA_VER}/delta-${DELTA_VER}-x86_64-unknown-linux-gnu.tar.gz" \
        "a2d476b8091d655b8d4b5097935a01849938d16864548ac2cfd4191ebe240752" "$rel_tmp/delta.tar.gz"
      tar -xzf "$rel_tmp/delta.tar.gz" -C "$rel_tmp"
      sudo install -m 755 "$rel_tmp/delta-${DELTA_VER}-x86_64-unknown-linux-gnu/delta" "$BIN/delta"

      fetch_verified "https://github.com/sharkdp/hyperfine/releases/download/${HYPERFINE_VER}/hyperfine-${HYPERFINE_VER}-x86_64-unknown-linux-gnu.tar.gz" \
        "ae2beda2ac99c098427e4f755244552daf20e514422889cca6d44421e2d93c87" "$rel_tmp/hyperfine.tar.gz"
      tar -xzf "$rel_tmp/hyperfine.tar.gz" -C "$rel_tmp"
      sudo install -m 755 "$rel_tmp/hyperfine-${HYPERFINE_VER}-x86_64-unknown-linux-gnu/hyperfine" "$BIN/hyperfine"
      ;;
    aarch64)
      echo "Note: BLAKE3 release 1.8.9 provides no prebuilt linux-arm64 b3sum binary; skipping b3sum." >&2

      fetch_verified "https://github.com/Wilfred/difftastic/releases/download/${DIFFT_VER}/difft-${DIFFT_VER}-aarch64-unknown-linux-gnu.tar.gz" \
        "0993a82a6708a24adc6c6b8de366924728ed08f537a5b488940082c8edc79353" "$rel_tmp/difft.tar.gz"
      tar -xzf "$rel_tmp/difft.tar.gz" -C "$rel_tmp"
      sudo install -m 755 "$rel_tmp/difft" "$BIN/difft"

      fetch_verified "https://github.com/dandavison/delta/releases/download/${DELTA_VER}/delta-${DELTA_VER}-aarch64-unknown-linux-gnu.tar.gz" \
        "116f1fc17f8eb68a41c2fb80222b6a5ff6c864403b224b7da71eb98264df6db8" "$rel_tmp/delta.tar.gz"
      tar -xzf "$rel_tmp/delta.tar.gz" -C "$rel_tmp"
      sudo install -m 755 "$rel_tmp/delta-${DELTA_VER}-aarch64-unknown-linux-gnu/delta" "$BIN/delta"

      fetch_verified "https://github.com/sharkdp/hyperfine/releases/download/${HYPERFINE_VER}/hyperfine-${HYPERFINE_VER}-aarch64-unknown-linux-gnu.tar.gz" \
        "f8244d1e17f8da23ee6b3ae2cdc04a6a185a450f6b74e09bff12e498038fcbc9" "$rel_tmp/hyperfine.tar.gz"
      tar -xzf "$rel_tmp/hyperfine.tar.gz" -C "$rel_tmp"
      sudo install -m 755 "$rel_tmp/hyperfine-${HYPERFINE_VER}-aarch64-unknown-linux-gnu/hyperfine" "$BIN/hyperfine"
      ;;
    *)
      echo "Unsupported Linux architecture for Group B binaries: $ARCH" >&2
      exit 1
      ;;
  esac
  rm -rf "$rel_tmp"
fi

# 5. Check the global copies, not any older per-user copy earlier on PATH.
failed=0
for tool in \
  ast-grep golangci-lint semgrep oasdiff squawk gopls yq rg fd ctags \
  jq file parallel normalizer oapi-codegen controller-gen scip-go zoekt zoekt-index \
  dasel gitleaks scip-typescript typescript-language-server jscodeshift tree-sitter \
  tsc b3sum difft delta hyperfine; do
  path="$BIN/$tool"
  [ -x "$path" ] || path=$(PATH=/usr/bin:/bin command -v "$tool" || echo "$path")
  if [ ! -x "$path" ]; then
    echo "FAIL $tool (missing)" >&2
    failed=1
    continue
  fi
  flag=--version
  case "$tool" in
    gopls|gitleaks) flag=version ;;
    zoekt-index) flag=-version ;;
    zoekt) flag=-h ;;
  esac
  if version=$("$path" "$flag" 2>&1 | grep -v "weak version" || true); [ -n "$version" ] && "$path" "$flag" >/dev/null 2>&1; then
    echo "OK   $path: ${version%%$'\n'*}"
  else
    # zoekt -h exits 2 on Go flag usage
    if [ "$tool" = "zoekt" ] && echo "$version" | grep -q "Usage:"; then
      echo "OK   $path: zoekt $ZOEKT_VER"
    else
      echo "FAIL $tool" >&2
      failed=1
    fi
  fi
  resolved=$(command -v "$tool" || true)
  if [ -n "$resolved" ] && [ "$resolved" != "$path" ] && [ "$resolved" != "/usr/bin/$tool" ]; then
    echo "WARN $tool on PATH resolves to $resolved instead of $path" >&2
  fi
done
exit "$failed"
