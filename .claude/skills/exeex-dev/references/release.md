# リリース

バージョン管理には `mix_version` を使う（`mix.exs` の deps にある）。タグは既定値の `vX.Y.Z`（注釈付き）。過去のリリースは `git tag` で確認する。

コミットメッセージは Conventional Commits に合わせるため、`-c` で指定する: `mix version -p -c "chore(release): v%s"`（`%s` は新しいバージョンに置き換わる）。`-c` を付け忘れると、既定値の `new version X.Y.Z` になる。v0.2.0 までのリリースコミットはこの既定値だった。

## 未コミットの変更に注意する理由

リリースでいちばん起きやすい事故は、作業中の変更がリリースに紛れ込むこと。経路は2つある。

- **`mix version` のコミット**: `mix.exs` を丸ごとコミットする。`mix.exs` に作業中の変更（例: Tidewave の alias や dev deps）があると、それもリリースのコミットに入る。未追跡ファイル（`memo.txt` など）があると確認のプロンプトが出る。これはコミットには入らない。
- **`mix hex.publish` のパッケージ**: コミットではなく **ディスク上のファイル** を固めて公開する。タグが正しくても、作業ツリーの `mix.exs` や `lib/` が変更されていれば、その内容が hex に出る。

なので、作業ツリーがきれい（`git status` が空、または未追跡の無関係なファイルだけ）な状態でバージョンを上げ、同じ状態で公開する、というのが基本。

## 手順

1. **事前確認**
   - `git status` と `git diff` で作業ツリーを確認する。未コミットの変更があれば、勝手に stash や commit をせず、ユーザーにどうするか聞く。選択肢の例:
     - リリースに含める → 先に別のコミットにしてもらう（またはユーザーの了承を得てコミットする）
     - リリースに含めない → ユーザーの了承を得て `git stash push -- <ファイル>` で退避し、公開まで終わってから `git stash pop` で戻す。退避中であることは必ず伝える
   - 退避したら `mix deps.get` を実行してから、以下の確認をきれいな作業ツリーで行う（退避で `mix.exs` の deps が変わるため）。
   - `main` ブランチで、リモートと同期していること（`git fetch && git status -sb`）。リリースに入れたい変更は、すべて PR で `main` にマージ済みであること。
   - リリースのコミット（`mix version` が作るもの）だけは、トピックブランチを使わず `main` の上で作って直接 push する。PR で squash マージするとコミットが作り直され、タグが `main` の履歴から外れるため。`main` の保護で必須にしている CI の通過は、管理者の push には適用されない。
   - `mix test` が通ること。
   - `mix compile --warnings-as-errors --force` で警告がないこと。
2. **どのバージョンにするか決める**。前回のタグからの変更を `git log v<前回>..HEAD --oneline` と `git diff v<前回>..HEAD --stat` で見て、ユーザーと相談する。
   - 互換性のない変更 → major（`-M`）。ただし 1.0 未満なので minor を上げる運用でもよい。ユーザーに確認する。
   - 機能追加 → minor（`-m`）
   - バグ修正・依存の更新のみ → patch（`-p`）
   - `lib/` に変更がない（CI の設定だけ、など）なら、公開されるパッケージは前の版と中身が同じになる。それでもリリースするかをユーザーに確認する。
3. **README を確認する**。新しい構文や挙動が README に書かれているか。必要なら更新して、先にコミットする。
4. **ドキュメントを生成して確認する**: `mix docs`（`doc/` に出力。`.gitignore` 済み）。警告が出ないこと。
5. **バージョンを上げる**: `mix version -p -c "chore(release): v%s"`（minor なら `-m`）。`mix.exs` の `version:` が書き換わり、コミットとタグが作られる。未追跡ファイルがあると `Commit and tag as-is? [yN]` と聞かれて止まるので、Claude が実行するときは `yes | mix version -p -c "chore(release): v%s"` のように答えを渡す（未追跡ファイルはコミットに入らない）。終わったら `git show --stat HEAD` で、コミットの差分が `version:` の1行だけであることを確認する。
6. **公開前の最終確認**: `git status` がきれいで、`HEAD` がタグと一致していること（`git describe --exact-match`）。`mix hex.build` を実行すると、パッケージに入るファイルとバージョンを公開せずに確認できる（生成された `.tar` は消してよい）。
7. **ユーザーに確認してから公開する**（ここから先は外部に出る）:
   - `git push origin main && git push origin v<新バージョン>`
   - `mix hex.publish`（パッケージとドキュメントの両方を公開する）。hex の認証キーを開くためのローカルパスワードを求められるので、Claude からは実行できない（`--yes` を付けても `prompt_decrypt_key` で止まる。このときは何も公開されていない）。push まで済ませたら、ユーザーに `! mix hex.publish` で実行してもらい、終わったら知らせてもらう。
   - 手順1で stash したなら、公開が終わってから `git stash pop` で戻す、と最後に伝える。
8. 公開後の確認と後片付け:
   - `mix hex.info exeex` の `Releases:` に新しいバージョンがあること。
   - HexDocs にドキュメントが出ていること: `curl -sL -o /dev/null -w "%{http_code}\n" https://hexdocs.pm/exeex/<版>/getting-started.html` が `200`（`hexdocs.pm` から `exeex.hexdocs.pm` にリダイレクトされるので `-L` が必要）。
   - GitHub Actions（`.github/workflows/elixir.yml`）が通ったか確認する: `gh run list --limit 3`
   - 手順1で退避したなら `git stash pop` で戻し、`mix deps.get` を実行する。`mix.exs` の `version:` が新しい版のまま、退避した変更が戻っていることを確認する。
9. **GitHub Release を作成する**（v0.2.2 から作っている）。hex への公開を手順8で確認してから行う。外部に公開される操作なので、ノートの内容を見せてユーザーに確認する（ユーザーから作成を頼まれているときは不要）。
   - ノートは英語で書く。利用者に関係する変更を先に、PR 番号（`#18` など）付きで並べる。互換性のない変更や、利用者側で新しい警告が出うる変更は明記する。
   - 末尾に hex（`https://hex.pm/packages/exeex/<版>`）、HexDocs（`https://hexdocs.pm/exeex/<版>/`）、差分（`https://github.com/khattori/exeex/compare/v<前回>...v<版>`）へのリンクを付ける。
   - 作成: `gh release create v<版> --verify-tag --latest --title "v<版>" --notes-file <ノートのファイル>`。`--verify-tag` は、タグが push されていないときに失敗させるため（付けないと、`gh` が新しいタグを作ってしまう）。ノートのファイルはリポジトリの外に置く。
   - 確認: `gh release view v<版>`

## うまくいかないとき

- `mix version` を間違えて実行した場合: まだ push していなければ `git tag -d v<版>` と `git reset --hard HEAD~1` で戻せるが、どちらも破壊的なので必ずユーザーに確認してから行う。`reset --hard` は未コミットの変更も消すので、先に退避が必要かも確認する。
- hex に公開したものは取り消しに制限がある（公開後短時間なら `mix hex.publish --revert <版>`）。公開前の確認を怠らない。
