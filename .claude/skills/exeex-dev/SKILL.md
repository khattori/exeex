---
name: exeex-dev
description: ExEEx（EEx を拡張した Elixir テンプレートエンジン。include / block / super / macro / import を持つ）リポジトリでの開発作業の手順。lib/exeex/ の機能追加・バグ修正とテスト追加、hex へのリリース（mix version、タグ、hex.publish）、Elixir/OTP・GitHub Actions・deps の更新、Tidewave（mix tidewave と project_eval）を使った動作確認をカバーする。exeex リポジトリでコードを変更する、テンプレート構文を拡張する、エラーメッセージを直す、バージョンを上げる、リリースする、CI や依存を更新する、テンプレートの展開結果を試す、といった依頼では、明示的に頼まれていなくてもこのスキルを使うこと。
---

# ExEEx 開発ガイド

ExEEx は `EEx.Engine` を拡張したテンプレートエンジンのライブラリ（hex パッケージ `:exeex`）。
このスキルは、このリポジトリで繰り返し発生する作業の手順と、コードを読まないと分からない注意点をまとめたもの。

## コードの地図

| ファイル | 役割 |
|---|---|
| `lib/exeex.ex` | 公開 API: `render/2`, `render_string/2`, `compile/2`, `compile_string/2`。doctest あり |
| `lib/exeex/engine.ex` | 本体。`handle_expr` で AST を `Macro.prewalk` し、`handle_directive/2` が include / import / def / マクロ呼び出しを処理。`subst_blocks/3` 以降が block / super の置換 |
| `lib/exeex/adapter.ex`, `adapter/file_storage.ex` | テンプレートの読み込み元。`Application.get_env(:exeex, :adapter)` で実行時に切り替え |
| `lib/exeex/exceptions.ex` | `ExEEx.TemplateError`（エラーはすべてこれ） |
| `lib/exeex/template.ex` | `%ExEEx.Template{code, path, name}` と Inspect 実装 |
| `test/exeex_test.exs` | 主なテスト。`test/templates/*.txt` をレンダリングして比較 |
| `docs/design.md` | 内部の仕組みの説明（処理の流れ、include / block / super / マクロの実装、プロセス辞書の状態）。エンジンを変更する前に読む |

設計上のポイント:
- 状態の一部はプロセス辞書にある（`ExEEx.Engine.BlockStack`、`:exeex_macro_defs`）。コンパイルは呼び出したプロセスの中で完結する前提なので、並行化やプロセスをまたぐ変更をするときは注意する。
- ディレクティブの引数は **文字列リテラル** でなければならない（`include`、`block` の名前など）。違反は `ExEEx.TemplateError` で、メッセージは `"<説明>: <file>:<line>.<column>"` という形式で揃えてある。新しいエラーもこの形式に合わせる。
- include / import の循環は `read_path/3` が検出する。

## 作業の選び方

依頼に合わせて、対応する reference を読んでから作業する。

- **機能追加・バグ修正・エラーメッセージの変更** → `references/feature.md`
- **リリース（バージョンを上げる、タグ、hex への公開）** → `references/release.md`
- **Elixir/OTP、GitHub Actions、deps の更新、警告の修正** → `references/upgrade.md`
- **動いているアプリでテンプレートの展開結果を試す** → `references/tidewave.md`

どの作業でも、最後に `mix test` が通ることを確認してから完了とする。doctest（`lib/exeex.ex` の `iex>` 例）もテストに含まれる。

コードを変更したときは `mix dialyzer` も警告 0 件で通す（CI の `Dialyzer` ジョブでも実行される）。初回だけ PLT を `_build/plts` に作るので 1 分ほどかかる。戻り値を意図的に捨てる箇所は `_ = ...` と書く。

## 作業全体の決まり

- `git push`、タグの push、`mix hex.publish` は外部に公開される操作なので、実行前に必ずユーザーに確認する。
- ブランチ戦略は GitHub Flow。`main` は常にリリースできる状態に保つ。
  - 変更は `main` から切った短命のトピックブランチで行い、PR を出して `main` に squash マージする。`main` に直接コミットや push をしない（例外はリリースのコミットだけ。`references/release.md` を参照）。
  - ブランチ名はコミットの type に揃える: `feat/<内容>`、`fix/<内容>`、`docs/<内容>`、`ci/<内容>`、`build/<内容>`、`chore/<内容>` など。
  - squash マージでは PR のタイトルが `main` のコミットメッセージになるので、PR のタイトルも Conventional Commits 形式にする。
  - `main` にマージするには CI（`Build and test`）が通っている必要がある。マージしたブランチは GitHub が自動で消す。ローカルのブランチは `git switch main && git pull && git fetch --prune` のあと、`git diff --quiet <ブランチ> main && git branch -D <ブランチ>` で片付ける。squash マージでは元のコミットが `main` に残らないので、`git branch -d` は「not fully merged」で失敗する。そのため、中身が `main` と同じことを `git diff --quiet` で確かめてから `-D` で消す（差分があれば消さずにユーザーに聞く）。
  - PR のマージはユーザーが行う。Claude はマージしない。
  - `develop` ブランチは使わない（以前は `develop` → `main` の PR で運用していた）。
- コミットはユーザーに頼まれたときだけ行う。メッセージは [Conventional Commits 1.0.0](https://www.conventionalcommits.org/ja/v1.0.0/) に従い、英語で書く: `<type>[(scope)][!]: <description>`。
  - type の目安: 機能追加 `feat`、バグ修正 `fix`、テストだけ `test`、README や @doc だけ `docs`、内部の整理 `refactor`、deps や mix.exs `build`、GitHub Actions `ci`、その他の雑務 `chore`。
  - scope は任意。使うなら `engine`、`adapter`、`deps`、`release` など変更した場所。
  - 互換性のない変更は `feat!:` のように `!` を付けるか、フッターに `BREAKING CHANGE: <説明>` を書く。
  - 例: `feat(engine): support super in nested blocks`、`fix: report file and line for invalid include`、`ci: bump Elixir to 1.20`、`build(deps): update ex_doc to 0.41`
  - 2026-12 より前の履歴は `Bump Elixir version up to 1.18` のような自由形式。新しいコミットでそれに合わせる必要はない。
- コード中のコメントは日本語でよい（既存コードがそうなっている）。
- 作業ツリーに作者の未コミット変更（`memo.txt` など）があることがある。自分が変更していないファイルを勝手にコミットしたり、消したり、stash したりしない。どう扱うかはユーザーに聞く（リリースのときに特に重要。理由は `references/release.md`）。
