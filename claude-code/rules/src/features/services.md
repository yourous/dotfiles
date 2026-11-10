---
paths:
  - "**/services/*.ts"
---

# services Rules

services を実装する前に、この規範を理解してから書け。
ESLint (`@yasainet/eslint-config`) が最終保証だが、error message をすり抜けるための実装はするな。
error が出たら「意図」に寄せて直せ。規約の裏をかいて黙らせるな。

services は features の orchestration 層。分岐・合成・複数 I/O をまとめるのが責務。

## 位置

- 呼ばれる: 同一 feature の loaders / actions から
- 呼ぶ: queries / schemas / types / configs / utils と `@/utils`。他 feature の services は import するな
- file 名は `server` / `client` / `admin` / `anon`（動く場所と権限）。`server.ts` は `admin` を import できない

## 禁止構文

- try-catch 禁止（`yasainet/no-try-catch`）。外部 SDK の reject を値に畳むのは lib の責務（例: `toPayjpResult`）
- 名指しできる失敗は自分で書いた message を値で返す（そのまま画面に出る）:
  - `T | null` / `{ data, error }` / 空デフォルト のいずれか
- 名指しできない失敗は throw のまま流す。画面は `error.tsx`、記録は `instrumentation.ts` が受け持つ
- logger 禁止。ログを書くのは Route Handler だけ
  - 画面に理由を出さない想定内の失敗（例: カード登録の拒否、PAY.JP の課金失敗）は、値を返す直前に同一 feature の `queries/sentry.ts` を呼んで Sentry Logs に残す。Issues には送らない
- `@/` パスの動的 import 禁止。内部依存は `services/<prefix>.ts` を作る（外部 npm の cold-start 遅延 import のみ可）

## dead fallback の禁止

- error message の dead fallback を書くな。この分岐に来た時点で error は既知 — error をそのまま返す
- nullable error の dead fallback を書くな。`if (error)` で判定し error をそのまま返す

> [!NOTE]
> 失敗の扱いを「値で返す」か「throw のまま流す」の 2 通りに限るのは、error の経路を 1 本に保つため。
> services が try-catch すると想定外の例外まで値に畳まれ、Sentry に届かなくなる。
> 利用者が直せる失敗だけを message にし、それ以外は Next.js に任せよ。

## 責務

- 分岐・合成・複数 query の orchestration はここに置く
- mapping（snake/camel 変換）は services でのみ行う（service 境界で DB ⇄ app を変換）
- export 関数の返り値に `any` を残すな（public な層は型を確定させる）

> [!NOTE]
> 失敗の表現はケースで選ぶ。
> `T | null` は単純な不在、`{ data, error }` は呼び出し側が error を見たいとき、
> 空デフォルト（空配列等）は失敗を正常系に畳んでよいとき。
