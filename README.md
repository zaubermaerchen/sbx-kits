# sbx-kits

[Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) で使う、自分用の v3 mixin kit です。

| kit | 内容 |
|---|---|
| [`go`](go) | Go 本体、`go test -race` と cgo に使う GCC、Go モジュールの取得先への通信許可 |
| [`agent-config`](agent-config) | Codex と Claude Code で共通に使う指示、サブエージェントの役割、スキル、Stop hook、`hc` 用の環境変数の引き継ぎと端末の設定 |

## 使い方

`sbx` 0.45 以降が必要です。

kit のビルドで `OCI exporter is not supported for the docker driver` と表示される場合は、専用のビルダーを一度だけ作り、使うシェルで指定します。

```console
docker buildx create --name kit-builder --driver docker-container --bootstrap
export BUILDX_BUILDER=kit-builder
```

手元のディレクトリから使う場合は、`sbx-kits` をクローンした場所を指定します。

```console
sbx run codex --name <名前> --kit <sbx-kits>/go --kit <sbx-kits>/agent-config <プロジェクト>
```

GitHub から直接使う場合は、先に取得元を許可します。この設定は一覧全体を置き換えるので、すでに追加した取得元があれば一緒に指定してください。

```console
sbx settings set kit.allowedSources '["docker.io/","github.com/zaubermaerchen/"]'
sbx run codex --name <名前> \
  --kit "git+https://github.com/zaubermaerchen/sbx-kits.git#ref=<ブランチかタグ>&dir=go" \
  --kit "git+https://github.com/zaubermaerchen/sbx-kits.git#ref=<ブランチかタグ>&dir=agent-config" \
  <プロジェクト>
```

`ref` にコミット ID は使えません。このリポジトリの ID は SHA-256 の64桁で、`sbx` 0.57.0 はブランチ名として探して失敗します。

kit の変更は既存のサンドボックスには反映されません。更新したら、別の名前で新しく作ります。

## プロジェクト側との分担

`agent-config` には、どのプロジェクトでも同じ内容だけを置きます。仕様、設計上の制約、検証コマンドは各プロジェクトの `AGENTS.md` に、レビューで重視する点は `REVIEW.md` に書きます。

`CLAUDE.md` も置くプロジェクトでは、`CLAUDE.md` に `@AGENTS.md` と書いて取り込みます。`CLAUDE.md` があると、Claude Code は `AGENTS.md` を直接は読みません。

`agent-config` を使うプロジェクトには、同名の役割やスキルを残さないでください。どちらが使われるかは種類とクライアントで異なります。

- 役割: Claude Code ではプロジェクト側が優先されます。
- スキル: Claude Code では kit 側が優先され、Codex では両方が候補に出ます。

プロジェクトごとに手順を変えたいときは、スキルを複製せず、そのプロジェクトの `AGENTS.md` に違いを書きます。

## Stop hook

`agent-stop-hook` は、エージェントが作業を終えるときにプロジェクトの `scripts/check.sh` を実行し、失敗したら作業に差し戻します。差し戻しは1ターンに3回までです。`scripts/check.sh` がないプロジェクトでは何もしません。

使うプロジェクトでは、`.claude/settings.json` と `.codex/hooks.json` の `Stop` に次のコマンドを登録します。引数は検査の対象にするファイルで、ブランチでどれも変わっていなければ検査を省きます。kit がない環境では何もせずに終わります。

```sh
command -v agent-stop-hook >/dev/null || exit 0; agent-stop-hook '*.go' go.mod go.sum
```

Codex では、登録後と変更後に `/hooks` で承認が必要です。

## `hc machine add` で使うとき

[herdr-core](https://github.com/herdrdev/herdr-core)（`hc`）は、接続先で本体を起動するときに環境変数を消し、ログインシェルが設定するものだけを残します。そのため、`hc machine add <名前>.sbx` でつなぐと、プロキシの設定や `GH_TOKEN` などが端末に渡らず、Codex が MCP の初期化で失敗したり、`gh` が未ログインになったりします。

`agent-config` は、`hc machine add` の接続が本体を起動したときに、足りない変数を接続元のプロセスから引き継ぎます。引き継ぐのは、プロキシ、証明書、認証情報など、サンドボックス全体で使う変数だけです。一覧は [`hc-environment.bash`](agent-config/lib/hc-environment.bash) にあり、自分で追加した変数が必要なら、ここに足します。

本体は、起動したときの環境変数を使い続けます。サンドボックスの中で `hc exec` などを使って先に本体を起動した場合は、そのコマンドだけの設定が残らないように、何も引き継ぎません。ただし、次の場合は例外です。

- 本体が止まっているときに、サンドボックスの中で `hc connect` や `hc server restart` を直接実行すると、そのシェルにある一覧の変数が引き継がれます。
- `hc server restart --fresh` で変数を変えた後に本体が異常終了すると、端末が残っていれば、変更前の値に戻ることがあります。値を確実に変えたいときは、`sbx stop <名前>` で止めてから接続し直します。

このスクリプトは値をファイルに書きません。ただし、systemd のユーザーサービスが使える環境では、`hc` が環境変数を本人だけが読めるファイル（権限 0600）に保存します。

この処理は `hc` の内部の変数 `HC_LOGIN_CAPTURE` とコマンド名を使うため、`hc` の更新で効かなくなることがあります。次のコマンドで `ok` と出なければ、引き継がれていません。

```console
hc exec --on <名前> sh -c 'echo "${HTTP_PROXY:+ok}"'
```

サンドボックスの中で先に本体を起動していた場合は、`sbx stop <名前>` で止めると、次の接続で引き継がれます。止めると、動いている端末も終わります。

`hc` で開く端末は bash になります。`agent-config` が、サンドボックスの `~/.config/herdr-core/config.toml` に設定を置くためです。`ssh <名前>.sbx` で直接入ったときのシェルは変わりません。

## `agent-config` の変更

役割は Codex 用の TOML と Claude Code 用の Markdown に分かれています。指示文を変えるときは両方を揃えてください。スキルと共通の指示は、1つの元ファイルから両方に渡されます。

Codex のサブエージェントは親セッションの権限を引き継ぎます。役割ごとの読み取り専用は指示文で求めているだけで、書き込みを禁止する設定ではありません。
