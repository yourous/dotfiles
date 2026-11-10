---
paths:
  - "**/features/*/hooks/*.ts"
---

# hooks Rules

hooks を実装する前に、この規範を理解してから書け。
ESLint (`@yasainet/eslint-config`) が最終保証だが、error message をすり抜けるための実装はするな。
error が出たら「意図」に寄せて直せ。規約の裏をかいて黙らせるな。

hooks は client 側の状態と actions の呼び出しをまとめる層。

## 位置

- 1 行目は `"use client"`。file 名は `use-*.ts`
- 呼べるのは `@/components/ui`、`@/configs`、feature の actions / `loaders/client.ts` / types / configs / utils だけ
- 他 feature の hooks、`@/hooks`、`@/utils`、`@/components/*`（ui 以外）は import できない
  - 汎用の hook が要るなら feature の hooks に複製する（`use-router`、`use-polling`）
  - 純粋関数が要るなら feature の utils から re-export する（`localizeErrorMessage`）
- context の accessor（`useAuth` など）は context と同じ `src/components/*/contexts` に置く。hooks が他 feature の状態を要るときは引数で受け取る

## 禁止構文

- try-catch 禁止。actions の `{ data, error }` を見て state に写す
- logger 禁止

> [!NOTE]
> hooks を feature に閉じるのは、feature を丸ごと消せるようにするため。
> 複製で増える行は小さく、依存で増える結合は大きい。
