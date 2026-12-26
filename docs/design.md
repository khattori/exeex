# ExEEx の設計

ExEEx の内部の仕組みをまとめた開発者向けのメモ。利用者向けの説明は `guides/` にある。
このファイルは作者の設計メモ（`memo.txt`、2021-01）を、今の実装（v0.2.1）に合わせて書き直したもの。

## 全体の流れ

ExEEx は `EEx.Engine` を実装したエンジン `ExEEx.Engine` を使って、テンプレートを EEx でコンパイルする。
ディレクティブ（`include`、`block`、`super`、`def`、`import`、マクロ呼び出し）はすべて **コンパイル時** に処理され、
出来上がるのは普通の Elixir のコード（`%ExEEx.Template{code: ...}`）。`ExEEx.render/2` はそれを `Code.eval_quoted/2` で評価するだけ。

```
ExEEx.compile_string/2
  ├─ BlockStack.init()                         # プロセス辞書の状態を初期化
  ├─ EEx.compile_string(source, engine: ExEEx.Engine, file:, dir:, includes: [])
  │    └─ 式ごとに ExEEx.Engine.handle_expr/3
  │         └─ Macro.prewalk(ast, state, &handle_directive/2)
  │              ├─ include        → do_include/6（対象をコンパイルして AST を差し込む）
  │              ├─ import         → do_import/3（マクロ定義だけを取り込む）
  │              ├─ def @name      → state.macros に登録
  │              ├─ @name(...)     → expand_macro/6（本体を展開して差し込む）
  │              └─ block / super  → ここでは何もしない（AST に残る）
  └─ subst_blocks(code, file_name)            # 残った block を既定の本体で置き換える
```

## EEx が式を処理する順番

EEx は `do ... end` を持つ式を、**内側から** エンジンに渡す。

```eex
<%= include "layout.eex" do %>
  <%= block "title" do %><%= @heading("Home") %><% end %>
<% end %>
```

この例では、まず `@heading("Home")` が `handle_expr` に渡されてマクロ展開され、次に `block "title" do ... end`、
最後に `include ... do ... end` が、すでに処理済みの本体を AST として持った状態で渡される。

ここから次の性質が出てくる。

- include の本体に書いたマクロ呼び出しは、include を処理する時点ですでに展開されている
  （`memo.txt` の「BODY をマクロ展開して」はこのことを指していた。今は明示的に `expand_macro` を呼んでいるわけではない）。
- マクロ本体の中のマクロ呼び出しは `def` より先に展開されるので、呼び出すマクロは先に定義されていなければならない。
- `handle_begin/1` と `handle_end/1` は `EEx.Engine` にそのまま委ねている。`do ... end` の内側で変更した状態は外側に戻らないので、
  `<%= if ... do %>` の中で `def` したマクロは、その外側では使えない。

## include

### 本体がない場合

```eex
<%= include "name" %>
```

`handle_directive({:include, _, [path]}, state)` が `do_include/6` を呼ぶ。
対象を読み込み、同じエンジンでコンパイルし、`subst_blocks/3` でブロックを置き換えた AST をその場に差し込む。
このとき、呼び出し元から受け継いだブロックの上書き（`state.block_envs`）もそのまま渡すので、
上の階層で上書きされたブロックは、include 先のさらに先まで届く。

### 本体がある場合

```eex
<%= include "name" do %>
  <%= block "header" do %>...<% end %>
<% end %>
```

1. `make_blockenv/2` で本体をたどり、上書きするブロックを集める。
   - `block_env`: ブロック名 → 上書きする本体（本体のない `block "x"` は `nil` = 空で上書き）
   - `block_params`: ブロック名 → 書かれた場所（`undefined block name` のエラーで使う）
   - `inner_blocks`: 上書きする本体の中で新しく宣言されたブロックの名前（さらに上の階層から上書きできるようにするため）
   - 同じ名前を 2 回上書きすると `block "x" already exists` になる。
2. `[block_env | state.block_envs]` を新しいブロック環境として `do_include/6` を呼ぶ。
3. 本体のうち、ブロック以外の部分（テキストなど）は捨てられる。

### do_include/6 の中身

```
read_path(path, dir, includes)       # パスを解決し、循環を検出し、アダプターで読む
BlockStack.push()                    # この include 用のブロック名の集合を積む
EEx.compile_string(text, block_envs:, includes: [file_path | includes], ...)
subst_blocks(ast, name, block_envs)  # ブロックを置き換え、定義されていたブロック名を返す
BlockStack.add(block_names)          # include 先で定義されていたブロック
BlockStack.add(inner_blocks)         # 上書きの本体で新しく宣言したブロック
BlockStack.merge_and_pop()           # 親の集合にまとめる
BlockStack.check(block_params)       # 上書きしたブロックが実在するか確かめる
wrap_guard(ast)
```

`BlockStack` を使うのは、include 先がさらに別のテンプレートを include していても、
そこで定義されたブロックを上書きできるようにするため（`sub5.txt` → `sub4.txt` → `main.txt` のテストがこの例）。

## block と super の置き換え（subst_blocks/3）

include 先のコンパイルが終わったあと、`subst_blocks(ast, name, block_envs)` が次の順で処理する。

1. `extract_block/2` で、テンプレートの中の `block` の既定の本体を集める（`blocks`）。
2. `subst_block/2` で、各 `block` を置き換える。置き換える本体は `block_envs` を `merge_envs/2` で畳み込んで決める。

`block_envs` は、近い include の上書きが先頭に来るリスト。`merge_envs/2` は先頭から順に

- その階層の上書きの本体にある `super` を、ひとつ手前までで決まった本体（既定の本体に、より近い階層の上書きを重ねたもの）で置き換え、
- その階層の上書きを重ねる。

そのため、**最も遠い（いちばん外側の）テンプレートの上書きが勝ち**、`super` はひとつ内側の階層の本体を指す。

```
super.eex  :  block "body" = "In super"            （既定の本体）
sub.eex    :  block "body" = super <> "(In sub)"   （block_envs の先頭）
→ "In super(In sub)"
```

置き換えが残らなかった `super` は、`super directive must be in an include block` になる。
トップレベルのテンプレートは `ExEEx.compile_string/2` が `block_envs: []` で `subst_blocks` を呼ぶので、既定の本体がそのまま使われる。

## マクロ

### 定義

```eex
<%= def @name(arg1, arg2 \\ default) do %>BODY<% end %>
```

`handle_directive` が `state.macros` に `name => {args, arities, body}` を登録し、`def` 自体は `nil`（出力なし）になる。

- `args`: `[arg1: :mandatory, arg2: {:optional, default}]`
- `arities`: 受け付ける引数の数の範囲（必須の数..全部の数）
- 同じ名前の再定義は `duplicate macro definition`、引数名の重複は `duplicate macro argument`。
- 引数の数ごとに別のマクロを定義すること（オーバーロード）はできない。

### 展開

`@name(...)` は `expand_macro/6` で、本体の AST に引数の AST を埋め込んだものに置き換わる（関数呼び出しではない）。
`subst_param/2` は本体の `@x` を次のように扱う。

- `x` が引数なら、渡された引数の AST に置き換える。
- そうでなければ `EEx.Engine.handle_assign/1` に渡し、`assigns` の値として扱う。

引数かどうかは `Keyword.get(env, name)` が `nil` かどうかで判断している。
そのため、引数の値の AST が `nil` のとき（デフォルトが `nil`、または `@f(nil)` のように `nil` を直接渡したとき）は assigns として扱われ、
`assigns` が定義されていないのでコンパイルエラーになる。変数を渡した場合は、実行時の値が `nil` でも問題ない。

### マクロの外の @x

`ExEEx.Engine.handle_expr/3` は最後に `EEx.Engine.handle_expr/3` を呼ぶが、`EEx.Engine` 自体は `@x` を assigns に変換しない
（変換するのは `EEx.SmartEngine`）。そのため、マクロの外の `<%= @x %>` はそのまま Elixir の `@` として評価され、
`cannot invoke @/1 outside module` になる。

### import

```eex
<% import "macros.eex" %>
<% import "macros.eex", as: ns %>
```

`do_import/3` が対象を同じエンジンでコンパイルし、`handle_body/1` がプロセス辞書の `:exeex_macro_defs` に残したマクロの定義を取り込む。
コンパイルした出力は捨てる。`as:` がない場合は `state.macros` に、ある場合は `state.namespaces[ns]` に入る。
`ns::@name(...)` は `state.namespaces` から探して展開する。

import したファイルが名前空間なしで import したマクロは、そのファイルのマクロとして一緒に取り込まれる。名前空間付きで import したものは取り込まれない。

## 変数のスコープ（wrap_guard/1）

include の結果、ブロックの本体、マクロの本体は、すべて `(fn -> ... end).()` で包んで差し込む。
無名関数は外側の変数を参照できるので、テンプレート変数は include 先やマクロの中でも見える。
一方で、中で代入した変数は外に漏れない。

## パスの解決と循環の検出（read_path/3）

- `"/"` で始まるパスはそのまま、それ以外は呼び出し元のテンプレートのディレクトリ（`state.dir`）と結合し、アダプターの `expand_path/1` で絶対パスにする。
- `includes` は、いまコンパイルしているテンプレートまでの include / import の連なり。展開したパスがすでにその中にあれば
  `detected cyclic include/import` になる。同じテンプレートを並べて何度も include するのは循環ではないので問題ない。
- 読み込みは `ExEEx.adapter()` で取得したアダプターの `read/1` で行う。アダプターは読み込みのたびに取得する。

## プロセス辞書に置いている状態

| キー | 中身 | 使い道 |
|---|---|---|
| `:exeex_block_stack` | ブロック名の集合のスタック（`ExEEx.Engine.BlockStack`） | include 先で定義されたブロックを集め、上書きが実在するか確かめる |
| `:exeex_macro_defs` | 直前にコンパイルしたテンプレートのマクロ定義 | `import` で、コンパイルしたファイルからマクロ定義を受け取る |

どちらも 1 回のコンパイルが呼び出したプロセスの中で完結する前提。別々のプロセスで別々のテンプレートをコンパイルするのは問題ない。

## エラー

ディレクティブのエラーはすべて `ExEEx.TemplateError` で、メッセージはなるべく `"<説明>: <file>:<line>.<column>"` の形にそろえる。
`<file>` はテンプレートのベース名（文字列から作った場合は `nofile`）。
