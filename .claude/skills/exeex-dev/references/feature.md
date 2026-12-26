# 機能追加・バグ修正

## 進め方

1. **再現する**。まず最小のテンプレートで現象を確認する。文字列で済むなら `ExEEx.render_string/2`、ファイルが必要なら `test/templates/` に置いて `ExEEx.render/2`。
   - Tidewave が動いていれば `project_eval` で試すのが速い（`references/tidewave.md`）。動いていなければ `mix run -e '...'` でよい。
2. **失敗するテストを先に書く**（下の「テストの書き方」）。
3. **`lib/exeex/engine.ex` を直す**。新しいディレクティブは `handle_directive/2` に節を追加する。最後の `defp handle_directive(ast, state), do: {ast, state}` は全部を受けるので、新しい節はそれより前に置くこと。block / super に関わる変更は `subst_block` / `make_blockenv` / `merge_envs` の側。
4. **`mix test` で全テストを通す**。`mix test test/exeex_test.exs:<行番号>` で1件だけ実行できる。
5. **ドキュメントを合わせる**。ユーザーから見える構文や挙動が変わったら `README.md` の該当セクションを、公開関数の挙動が変わったら `lib/exeex.ex` の `@doc` と doctest を更新する。

## テストの書き方

`test/exeex_test.exs` のスタイルに合わせる。

```elixir
test "説明（英語）" do
  assert ExEEx.render("test/templates/foo.txt") == """
期待する出力
"""
end

test "xxx error" do
  assert_raise ExEEx.TemplateError, fn ->
    ExEEx.compile_string("<%= ... %>")
  end
end
```

注意点:
- テンプレートのパスは **リポジトリのルートからの相対パス**（`"test/templates/..."`）。`mix test` はルートで実行される前提。
- include 先のパスは、include を書いたテンプレートのディレクトリからの相対パスで解決される（`state.dir`）。サブディレクトリの例は `test/templates/subdir/`。
- 期待値のヒアドキュメントは行頭から書かれている（インデントすると出力にない空白が入る）。テンプレートの末尾の改行や `<% end %>` のあとの改行が出力に残るので、期待値の末尾の空行の数は実際に `IO.inspect` して確かめる。
- 既存のエラーのテスト（`"invalid include type"` など）の多くは `assert_raise ExEEx.TemplateError, fn -> ... end` で **例外の型だけ** を見ていて、メッセージの中身は確かめていない。エラーメッセージについての依頼では、既存のテストが通るだけでは確認にならないので、メッセージまで検証するテストを書く: `assert_raise ExEEx.TemplateError, "完全なメッセージ", fn -> ... end`、または `~r/.../`。「直す必要がなかった」場合も、確認した挙動をテストとして残しておくと、後の変更で壊れたときに気づける。
- 新しいテンプレートファイルは用途がわかる名前にする（既存: `cyclic_error*.txt`、`dup_block_error.txt`、`macro*.txt`）。

## doctest の注意

`lib/exeex.ex` の doctest は `@doc """ ... """` の中にあるので、テンプレート中の `"` は `\\"`、改行は `\\n` とエスケープする（既存の例を参照）。例外の doctest は `** (ExEEx.TemplateError) メッセージ` の形で、メッセージ全文が一致する必要がある。

## カバレッジ

`MIX_ENV=test mix coveralls` でカバレッジを見られる。`mix.exs` に `preferred_cli_env` の設定がないので、`MIX_ENV=test` を付けないと「task not found」になる。現状 `engine.ex` は 100% なので、エラー処理の分岐を追加したら、その分岐を通るテストも書いて 100% を保つ。
