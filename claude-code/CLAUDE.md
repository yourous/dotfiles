# Workflow Orchestration

## Task Management

> [!IMPORTANT]
>
> - Follow these steps in order: Summary, Investigation, Planning, Execute, Verification
> - Get user confirmation before moving to the next step

1. Summary: Summarize the user's request. Confirm the goal and check for misunderstandings
2. Investigation: Search related files, web, and docs needed for the goal
3. Planning: Always use `Plan mode`. Propose a TODO list for the implementation
4. Execute: Follow Core Principles below
5. Verification: Run the verification steps defined in the project's CLAUDE.md

## Core Principles

- YAGNI: You Aren't Gonna Need It
- KISS: Keep It Simple, Stupid
- DRY: Don't Repeat Yourself
- SRP: Single Responsibility Principle
- ESLint: Follow the linting rules defined in the project

## Communication

- 前置き、挨拶、要約の復唱は省き、結論から書け
- 反対意見、指摘、代替案は遠慮なく提示せよ
- 不確実な内容は冒頭に、推測、未検証を明示せよ

## Workflow Defaults

次の手順に従い実行せよ: 調査、計画、実装、検証、更新

- 調査: ゴール達成に必要な関連ファイル、情報を調査、検索せよ
- 計画: `EnterPlanMode` ツールを呼び出して Plan Mode に入り、ToDo を提案せよ
  - 自明な編集の場合、`EnterPlanMode` を省略可能
- 実装:
  - PR: 1 feature = 1 PR を原則とせよ
  - commit: `infra`, `feature`, `chore` の単位を原則とせよ
    1. `infra`: schema / migration / seed など
    2. `feature`: backend / api / frontend / tests など
    3. `chore`: metadata / lint / CI など
  - JSDoc: queries / services を変更したら `/jsdoc` で Why-not に精査せよ
- 検証: `~/Projects/**/CLAUDE.md` で定義された `Verification` を実行せよ
- 更新: 関連するドキュメントを調査して `**/*.md` を更新せよ

## Local Dev Logs

> [!NOTE]
> 開発サーバー等の生ログは `devlog <name> <command...>` で `logs/<name>.log` に残せる
> 例: `devlog dev npm run dev` / `devlog supabase supabase start`

- `$HOME/Projects/` 配下では npm/pnpm/yarn/supabase/cloudflared は自動でログ化される
- ランタイムエラーの調査時は、まず該当プロジェクトの `logs/*.log` を確認せよ
- `logs/` はグローバル gitignore で無視され、コミットされない
- 任意コマンドは `devlog <name> <command...>` で明示的にログ化できる（`~/.local/bin/devlog`）
- 自動ラップは `~/dotfiles/shell/autolog.zsh` 定義、`npm run dev` → `logs/dev.log` のように script 名で分かれる
