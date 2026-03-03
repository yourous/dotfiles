---
name: lessons
description: Record user feedback as a lesson entry using the standard template
argument-hint: <feedback>
disable-model-invocation: true
---

# Lessons

Record the following feedback as a new entry using the template below:

$ARGUMENTS

## Rules

- Append the new entry to the "Entries" section of this file
- When a pattern repeats, promote it to `rules/*.md` or eslint(`@yasainet/eslint`) rules

## Template

```markdown
## [Short Title] - [yyyy/mm/dd]

Project: [Project Name]

- Summary:
- Why:
- What:
- How:
```

## Entries

---

## PayJP Webhook副次作用の考慮 - 2026/03/03

Project: Comimaru (oyatsu)

- Summary: PayJPの関数を扱う際には、その関数が引き起こすWebhookの副次的な作用を必ず考慮する
- Why: PayJPのAPI呼び出しはWebhookイベントを発火させ、Webhookハンドラが副次的に実行されるため、重複処理や意図しない挙動を防ぐ必要がある
- What: 例として `addCard` (`src/features/payjp/domain/payjp.domain.ts`) → `payjpRepository.insertCustomerCard` 実行 → PayJPが `"customer.card.created"` Webhookを送信 → `src/app/api/payjp/webhook/route.ts` で受信 → `handleCustomerCardCreatedEvent` が副次的に実行される
- How: PayJPドメイン関数の修正・追加時は、対応するWebhookイベントハンドラ (`src/app/api/payjp/webhook/route.ts`) を必ず確認し、副作用の連鎖を把握した上で実装する
