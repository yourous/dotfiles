---
paths:
  - "**/features/*/actions/*.ts"
---

# actions Rules

actions を実装する前に、この規範を理解してから書け。
ESLint (`@yasainet/eslint-config`) が最終保証だが、error message をすり抜けるための実装はするな。
error が出たら「意図」に寄せて直せ。規約の裏をかいて黙らせるな。

actions は Server Action。hooks と client component が呼ぶ唯一の server 側の入口。

## 位置

- 1 行目は `"use server"`（`yasainet/directive`）。全 export が公開エンドポイントになることを前提に書け
- 呼ばれる: hooks、client component、server component の `<form action>`
- 呼ぶ: services（同一 feature）。configs / types / utils も可。queries は呼ぶな
- client から polling で読む値（注文状態、決済状態）も actions に置く。hooks は `loaders/server.ts` を import できない

## file 名

- `server.ts` / `admin.ts`。services/admin を使うなら `admin.ts`（`server.ts` は `admin` を import できない）
- 本人照合は services が `getUser()` で行う。actions は引数の userId を信用するな

## 禁止構文

- try-catch 禁止。services の `{ data, error }` をそのまま返す
- logger 禁止。想定外の失敗は throw のまま流し、`instrumentation.ts`（Sentry）が記録する
- `redirect` / `revalidatePath` / `updateTag` / `refresh` は services でなく actions で呼ぶ

> [!NOTE]
> page は actions を import できない。page から呼びたい `<form action>` は client component に持たせる。
> `"use server"` の関数は誰でも呼べるため、環境で挙動を変える処理（テスト承認など）は中でガードする。
