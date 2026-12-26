# Tidewave での動作確認

`mix.exs` の `tidewave` エイリアスで、Tidewave の MCP サーバーを起動できる（dev 専用）。

```
mix tidewave
```

`http://localhost:4000/tidewave/mcp` で待ち受ける（loopback のみ）。起動はユーザーが別のターミナルで行うのが基本。起動していないときは `mix run -e '...'` で代わりに試せる。

ExEEx は Phoenix アプリではないので、Tidewave のツールのうち使うのは主に次の2つ:
- `project_eval`: 起動中のプロセスで Elixir コードを実行する
- `get_docs` / `get_source_location`: モジュールや関数のドキュメントとソースの場所（EEx 本体の実装を調べるときにも便利）

## コード変更の反映

Phoenix がないため、`project_eval` は **lib/ の変更を自動では読み込まない**。lib/ を編集したら、最初に次を実行する。

```elixir
IEx.Helpers.recompile()
```

`:ok` なら再コンパイル済み、`:noop` なら変更なし。これをしないと古いコードで試すことになり、直したのに直っていないように見える。

## よく使う確認

```elixir
# 文字列テンプレートの結果
ExEEx.render_string(~S|<%= block "a" do %>default<% end %>|)

# ファイルテンプレート（パスは起動したディレクトリ = リポジトリのルートからの相対）
ExEEx.render("test/templates/sub.txt")

# 生成されたコードを見る（block の置換やマクロ展開の結果を確かめたいとき）
ExEEx.compile("test/templates/sub.txt").code |> Macro.to_string() |> IO.puts()

# エラーメッセージの確認
try do
  ExEEx.render_string("<%= block invalid %>")
rescue
  e in ExEEx.TemplateError -> e.message
end
```

テンプレートに `"` が多いときは `~S|...|` を使うとエスケープが要らない。

確認できた挙動は、そのままテストに落とし込む（`references/feature.md`）。`project_eval` で試しただけでは、変更が正しいことの記録にならない。
