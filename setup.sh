#!/usr/bin/env bash
# dotfiles セットアップスクリプト (macOS / WSL Ubuntu / Linux 共通、冪等)。
# クローン後に `bash ~/dotfiles/setup.sh` を実行するとシンボリックリンク一式を作成する。
# bash / zsh のどちらから実行しても動く (ログインシェルが zsh でも問題ない)。
# OS 固有の挙動 (通知・WSL 用シェル設定) は実行時判定のスクリプト側が担うため、
# ここではリンク作成と環境チェックのみを行う。
set -euo pipefail

# zsh で実行された場合は BASH_SOURCE が無いため $0 に折り返す
DOT="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"

echo "==> ディレクトリ作成"
mkdir -p "$HOME/Projects" "$HOME/.claude" "$HOME/.local/bin" "$HOME/.config/git"

echo "==> Claude Code 設定をリンク"
ln -sfn "$DOT/claude-code/CLAUDE.md"     "$HOME/.claude/CLAUDE.md"
ln -sfn "$DOT/claude-code/settings.json" "$HOME/.claude/settings.json"
ln -sfn "$DOT/claude-code/hooks"         "$HOME/.claude/hooks"
ln -sfn "$DOT/claude-code/rules"         "$HOME/.claude/rules"
ln -sfn "$DOT/claude-code/skills"        "$HOME/.claude/skills"

echo "==> devlog / グローバル gitignore をリンク"
ln -sfn "$DOT/bin/devlog" "$HOME/.local/bin/devlog"
ln -sfn "$DOT/git/ignore" "$HOME/.config/git/ignore"
git config --global core.excludesFile "$HOME/.config/git/ignore"

echo "==> ~/.zshrc に共有設定の読み込みを追記 (未追記の場合のみ)"
LINE='source "$HOME/dotfiles/shell/zshrc"'
touch "$HOME/.zshrc"
grep -qxF "$LINE" "$HOME/.zshrc" || printf '%s\n' "$LINE" >> "$HOME/.zshrc"

# MCP: ユーザースコープの実体は ~/.claude.json のため、ファイル配置ではなく CLI で登録する。
# chrome-devtools のみ自動登録し、postgres / serena / context7 は README 記載の任意コマンドとする
# (context7 はプラグインと重複、postgres / serena はプロジェクト依存のため)。
if command -v claude >/dev/null 2>&1; then
  echo "==> MCP (chrome-devtools) をユーザースコープに登録"
  claude mcp add-json --scope user chrome-devtools \
    '{"type":"stdio","command":"npx","args":["chrome-devtools-mcp@latest"],"env":{}}' \
    2>/dev/null || echo "    (登録済みのためスキップ)"
else
  echo "==> claude CLI 未検出: インストール後に再実行すると MCP を登録できます"
fi

echo "==> 前提ツールの確認"
missing=()
for t in zsh git node npx direnv uvx gh claude; do
  command -v "$t" >/dev/null 2>&1 || missing+=("$t")
done
if [ ${#missing[@]} -gt 0 ]; then
  echo "    未インストール: ${missing[*]}"
  echo "    Ubuntu の場合の導入例:"
  echo "      sudo apt install zsh git direnv gh"
  echo "      Node.js: https://github.com/nvm-sh/nvm  /  uv: https://docs.astral.sh/uv/"
  echo "      Claude Code: curl -fsSL https://claude.ai/install.sh | bash"
else
  echo "    すべて揃っています"
fi

if [ "$(uname -s)" = "Linux" ] && [ "$(basename "${SHELL:-}")" != "zsh" ]; then
  echo "==> ログインシェルが zsh ではありません。変更するには: chsh -s \"\$(command -v zsh)\""
fi

echo "==> 完了。新しいシェルを開くか 'exec zsh' で反映されます"
echo "    Claude Code 初回は 'claude' を起動してログインし、"
echo "    プラグインは /plugin install context7@claude-plugins-official と"
echo "    /plugin install stripe@claude-plugins-official を実行してください (自動では入りません)"
