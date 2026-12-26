# 依存・環境の更新

このリポジトリでは「Elixir を上げる」「GitHub Actions を上げる」「deps を上げる」が定期的に発生する（例: `Bump Elixir version up to 1.18`、`Bump version up GitHub Actions`、`Update mix.lock`）。
1つのコミットでは1種類の更新にとどめると、履歴が読みやすく、問題が起きたときに戻しやすい。

## バージョンが書かれている場所

| 何を | どこ |
|---|---|
| 必要な Elixir のバージョン | `mix.exs` の `elixir: "~> 1.18"` |
| CI の Elixir / OTP | `.github/workflows/elixir.yml` の `elixir-version` / `otp-version` |
| CI のアクション | 同ファイルの `actions/checkout@v5`、`erlef/setup-beam@v1`、`actions/cache@v5` |
| 依存ライブラリ | `mix.exs` の `deps/0` と `mix.lock` |

手元の Elixir は `elixir --version` で確認する。

## Elixir / OTP を上げる

1. 手元の Elixir を目標のバージョンにする（ユーザーの環境の管理方法を聞く。asdf などを勝手にインストールしない）。
2. `mix deps.get && mix compile --force` で **新しい警告** を探す。Elixir が上がるたびに非推奨の書き方への警告が増える（過去の例: 1.12、1.18 で `engine.ex` の警告を直している）。
3. 警告を直し、`mix test` を通す。
4. `mix.exs` の `elixir:` の下限を上げるかどうかはユーザーに確認する。下限を上げると古い Elixir の利用者がこのライブラリを使えなくなる。
5. CI の `elixir-version` / `otp-version` を合わせる。setup-beam が扱える組み合わせかを確認する（Elixir と OTP には対応表がある）。`build` と `dialyzer` の両方のジョブを同じバージョンにする。

## GitHub Actions を上げる

各アクションの最新のメジャーバージョンを確認して書き換える（`gh api repos/actions/checkout/releases/latest --jq .tag_name` など）。変更は push しないと検証できないので、push はユーザーの確認を取ってから行い、`gh run watch` で結果を見る。

## deps を上げる

1. `mix hex.outdated` で古いものを確認する。
2. `mix.exs` のバージョン指定を更新し、`mix deps.update <名前>`（全部なら `mix deps.update --all`）。
3. `mix test`、`mix docs`（ex_doc を上げたとき）、`MIX_ENV=test mix coveralls`（excoveralls を上げたとき）が動くことを確認する。
4. ExEEx 自体の実行時の依存は `:eex` と `:logger` だけ（Elixir 標準）。deps はすべて dev / test 専用なので、利用者には影響しない。実行時の依存を追加したら、`mix.exs` の `dialyzer/0` の `plt_apps` にも追加する。

## Tidewave / bandit

`tidewave` と `bandit` は dev 専用で、`mix tidewave` エイリアスのために入れている（`references/tidewave.md`）。これらを上げたら `mix tidewave` が起動して MCP に接続できることを確認する。
