# aco-simulation

蟻コロニー最適化(ACO)アルゴリズムのシミュレーション。シミュレーションのホットパスはMoonBit(WebAssembly)で実装され、Reactアプリから利用する。

## ディレクトリ構成

```
aco-simulation/
├─ packages/
│  ├─ wasm-core/    # MoonBitソース。シミュレーションのホットパス(アリの行動計算・
│  │                 # フェロモン処理)を実装し、wasmにビルドする。dist/aco_core.wasm
│  │                 # はビルド成果物としてリポジトリにコミットされており、moon
│  │                 # ツールチェーンがなくてもアプリを動かせる。
│  └─ app/           # Reactアプリ本体。packages/wasm-core/dist/aco_core.wasmを
│                     # ロードしてシミュレーションを実行・描画する。
└─ mise.toml         # ツール・タスク管理
```

## 開発環境のセットアップ

このプロジェクトはツールバージョン・タスク管理に [mise](https://mise.jdx.dev/) を使用しています。

```bash
# ツール(bun, node)のインストール
mise install

# 依存関係のインストール
mise run install

# 開発サーバーの起動
mise run dev
```

その他のタスク一覧は `mise tasks` で確認できます(`build` / `lint` / `format` / `preview` / `test` / `test:ui` / `test:coverage` / `test:e2e` / `build:wasm`)。

`mise run test:coverage` はアプリの TypeScript / TSX を対象に C0・C1・C2・MCC を計測し、`packages/app/coverage/` に JSON と HTML を出力します。MoonBit コアは対象外です。

`test:e2e`はPlaywrightによるブラウザ実地確認(読み込み→描画→操作)を自動実行する。初回実行前に`mise exec -- bunx playwright install chromium`でブラウザバイナリを取得しておく必要がある(`moon` CLIと同様、npm経由ではなく専用のダウンローダーを使うため、`minimumReleaseAge`ゲートの対象外)。

## MoonBitコアの変更

`packages/wasm-core/`配下のMoonBitソースを変更した場合は、wasmビルド成果物を再生成してコミットする。

生成されるwasmはMoonBitの版によって変わるため、CIと同じ版を使う。固定した版は次のスクリプトで導入できる(SHA256を検証して`~/.moon-<版>`に展開する。普段使いの`~/.moon`は上書きしない)。対応しているのはmacOS(Apple Silicon)とLinux(x86_64)。

```bash
packages/wasm-core/scripts/install-moon.sh
```

表示された`export`を実行してから、ビルドする。

```bash
mise run build:wasm
```

### MoonBitの版を上げる

配布元は古い版を残さないことがある(以前使っていた0.10.7は取得できなくなった)。CIで`install-moon.sh`のダウンロードが失敗するようになったら、次の手順で版を上げる。

1. `https://cli.moonbitlang.com/version.json`で`moonc`の版を確認する
2. `packages/wasm-core/scripts/install-moon.sh`の版とSHA256を更新する。本体の値は`https://cli.moonbitlang.com/binaries/<版>/moonbit-<環境>.tar.gz.sha256`にある(URLの`+`は`%2B`と書く)。coreには公式の値が無いので、取得したファイルから計算する
3. スクリプトで導入し、`mise run build:wasm`で`dist/aco_core.wasm`を作り直して、同じコミットに含める

## CI

プルリクエストと`main`へのpushで、次を確認する(`.github/workflows/ci.yml`)。

- lint、フォーマット、型検査、本番ビルド、vitest
- MoonBitのテスト、JSからwasmを呼ぶスモークテスト、コミット済みのwasmがソースと一致すること
- Playwrightによるブラウザ確認
