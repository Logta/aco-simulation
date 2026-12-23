#!/usr/bin/env bash
#
# 固定した版の MoonBit ツールチェーンを SHA256 で検証して導入する。CI と手元で共用する。
#
#   MOON_HOME=<導入先> packages/wasm-core/scripts/install-moon.sh
#
# 導入先の既定は ~/.moon-<版>。普段使いの ~/.moon は上書きしない。
# 公式インストーラ(curl | sh)は、シェルの設定ファイルを書き換え、チェックサムも
# 検証しないため使わない。
#
# 版によって生成される wasm が変わる。版を上げるときは dist/aco_core.wasm も
# 作り直すこと(手順は README)。
set -euo pipefail

MOONBIT_VERSION="1.0.0-rc2+ca74ebe6d"
# 本体は配布元の *.tar.gz.sha256 と一致することを確認済み。
SHA256_LINUX_X86_64="bfc70b6806cc3f4bee8a15ef5ead4b74f152982801168cee663de4cc77d2d4ca"
SHA256_DARWIN_AARCH64="2f7c2a55efc04d699ac09421437615aced85bdd404561689cb7f465d597ce0b5"
# core には公式のチェックサムが無いため、取得したファイルから計算した値。
SHA256_CORE="34512ac4ba2847b4c372424dd068baf82a862a7c103bedac259f5b977cff8b64"

case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)
    target="linux-x86_64"
    target_sha256="$SHA256_LINUX_X86_64"
    ;;
  Darwin-arm64)
    target="darwin-aarch64"
    target_sha256="$SHA256_DARWIN_AARCH64"
    ;;
  *)
    echo "未対応の環境です: $(uname -s)-$(uname -m)" >&2
    exit 1
    ;;
esac

export MOON_HOME="${MOON_HOME:-$HOME/.moon-$MOONBIT_VERSION}"
if [[ -e "$MOON_HOME/bin/moon" ]]; then
  echo "既に導入されています: $MOON_HOME" >&2
  exit 0
fi

verify() {
  local expected="$1" file="$2" actual
  if command -v sha256sum >/dev/null; then
    actual="$(sha256sum "$file" | cut -d ' ' -f 1)"
  else
    actual="$(shasum -a 256 "$file" | cut -d ' ' -f 1)"
  fi
  if [[ "$actual" != "$expected" ]]; then
    echo "チェックサムが一致しません: $file (期待 $expected / 実際 $actual)" >&2
    exit 1
  fi
}

base_url="https://cli.moonbitlang.com"
url_version="${MOONBIT_VERSION//+/%2B}"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

curl -sSfL --retry 3 -o "$work_dir/moonbit.tar.gz" \
  "$base_url/binaries/$url_version/moonbit-$target.tar.gz"
curl -sSfL --retry 3 -o "$work_dir/core.tar.gz" "$base_url/cores/core-$url_version.tar.gz"
verify "$target_sha256" "$work_dir/moonbit.tar.gz"
verify "$SHA256_CORE" "$work_dir/core.tar.gz"

mkdir -p "$MOON_HOME/lib"
tar -xzf "$work_dir/moonbit.tar.gz" -C "$MOON_HOME"
tar -xzf "$work_dir/core.tar.gz" -C "$MOON_HOME/lib"
chmod +x "$MOON_HOME"/bin/* "$MOON_HOME/bin/internal/tcc"

export PATH="$MOON_HOME/bin:$PATH"
moon -C "$MOON_HOME/lib/core" bundle --target wasm --quiet
moon version --all

echo "PATH に追加してください: export MOON_HOME=\"$MOON_HOME\" PATH=\"$MOON_HOME/bin:\$PATH\""
