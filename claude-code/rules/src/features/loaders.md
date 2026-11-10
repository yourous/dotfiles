---
paths:
  - "**/features/*/loaders/*.ts"
---

# loaders Rules

loaders を実装する前に、この規範を理解してから書け。
ESLint (`@yasainet/eslint-config`) が最終保証だが、error message をすり抜けるための実装はするな。
error が出たら「意図」に寄せて直せ。規約の裏をかいて黙らせるな。

loaders は server 側の入口。page / Route Handler / server component が呼ぶ。

## 位置

- 呼ばれる: `src/app`、server component、`loaders/client.ts` だけは hooks からも
- 呼ぶ: services（同一 feature）。configs / types / utils も可。queries は呼ぶな
- `"use server"` 禁止。付けると全 export が公開エンドポイントになる

## file 名

- `server.ts` / `client.ts` / `admin.ts` / `anon.ts` のいずれか。動く場所と権限を表す
- `client.ts` はブラウザで動く入口（resumable upload、auth state の購読）。hooks が import できる唯一の loaders
- `admin.ts` は webhook / cron の入口。Route Handler が secret を検証してから呼ぶ。services/admin を使う handler もここ
- `server.ts` は `admin` を import できない

## 禁止構文

- try-catch 禁止。services の `{ data, error }` をそのまま返す
- logger 禁止。想定外の失敗は throw のまま流し、Route Handler か `instrumentation.ts` が受ける

> [!NOTE]
> loaders を薄く保つのは、page が services の分岐を知らずに済むようにするため。
> 値で返る失敗は page が表示を決め、throw は `error.tsx` が受ける。
