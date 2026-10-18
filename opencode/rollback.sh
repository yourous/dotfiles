#!/usr/bin/env bash
# rollback.sh: OpenCode 導入 (qc) を導入前の状態へ戻す / 戻ったことを検証する。
#   rollback.sh snapshot   導入前の指紋を baseline.txt に記録する (導入前に 1 回だけ実行)
#   rollback.sh verify     現在の指紋を baseline.txt と比較するだけ (何も変更しない)
#   rollback.sh            追加物 (brew の opencode / tap, ~/.config,.local/share,.cache の opencode, ~/.local/bin/qc,
#                          ~/.local/bin/ocgen, SSH トンネル) を削除してから verify する (確認プロンプトあり)
# qwen / llmgen / generate-character-image スキル / WSL 側 (Ollama, systemd) は導入時に一切触らない。
# したがって追加物を消せば導入前と同一になる。それを sha256 と一覧の diff で機械的に確かめる。
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOT="$(cd "$HERE/.." && pwd)"
BASE="$HERE/baseline.txt"
SKILL="$HOME/.claude/skills/generate-character-image"
WSL_HOST="${LLMGEN_SSH_HOST:-wsl}"
FWD="11434:127.0.0.1:11434"

fingerprint() {
  echo "## sha256: qwen 関連ファイル (導入で触らないもの)"
  shasum -a 256 "$DOT/bin/qwen" "$DOT/bin/llmgen" \
    "$SKILL/SKILL.md" "$SKILL/workflows.json" "$SKILL/characters.json" "$SKILL/scripts/llmgen.py" \
    | sed "s|$HOME|~|g"
  echo "## ~/.local/bin (名前 -> リンク先)"
  ls -l "$HOME/.local/bin" | awk 'NR>1{print $9, $10, $11}' | sed "s|$HOME|~|g"
  echo "## brew: opencode / ripgrep (opencode の依存) の有無"
  brew list --formula 2>/dev/null | grep -ixE 'opencode|ripgrep' || echo "(なし)"
  echo "## brew tap"
  brew tap 2>/dev/null
  echo "## opencode のディレクトリ"
  for d in "$HOME/.config/opencode" "$HOME/.local/share/opencode" "$HOME/.cache/opencode"; do
    if [ -e "$d" ]; then echo "exists: ${d/#$HOME/\~}"; else echo "absent: ${d/#$HOME/\~}"; fi
  done
  echo "## WSL ($WSL_HOST): Ollama のモデル登録と systemd 設定"
  ssh -o BatchMode=yes -o ConnectTimeout=5 "$WSL_HOST" '
    echo "--- ollama list (NAME ID SIZE)"; ollama list | awk "{print \$1, \$2, \$3, \$4}"
    echo "--- modelfile qwen38-hauhau:q5"; ollama show --modelfile qwen38-hauhau:q5 | grep -v "^#"
    echo "--- systemd override"; cat /etc/systemd/system/ollama.service.d/*.conf
  ' 2>&1 || echo "(WSL に接続できない)"
}

verify() {
  [ -f "$BASE" ] || { echo "baseline.txt が無い。導入前に 'rollback.sh snapshot' を実行していない" >&2; exit 2; }
  if diff -u "$BASE" <(fingerprint); then
    echo "OK: baseline と完全に一致 (導入前と同じ状態)"
  else
    echo "NG: 上の diff が baseline との差分 (- が導入前、+ が現在)"
    return 1
  fi
}

case "${1:-}" in
  snapshot)
    fingerprint > "$BASE"
    echo "記録した: $BASE ($(wc -l < "$BASE" | tr -d ' ') 行)"
    ;;
  verify)
    verify
    ;;
  "")
    echo "OpenCode の導入物を削除して導入前に戻す:"
    echo "  - SSH トンネル ($FWD) の停止"
    echo "  - brew uninstall opencode / brew untap anomalyco/tap (ripgrep は導入前に無かった場合のみ削除)"
    echo "  - rm -rf ~/.config/opencode ~/.local/share/opencode ~/.cache/opencode"
    echo "  - rm -f ~/.local/bin/qc ~/.local/bin/ocgen、rm -rf ~/.local/state/qc (AGENTS.md / plugins は ~/.config/opencode ごと消える)"
    echo "qwen / llmgen / スキル / WSL は触らない。"
    read -r -p "実行する? [y/N] " ans
    [ "$ans" = "y" ] || { echo "中止"; exit 1; }

    pkill -f -- "-L $FWD" && echo "トンネルを止めた" || echo "トンネルは無かった"
    if brew list --formula 2>/dev/null | grep -qix opencode; then brew uninstall opencode; else echo "opencode は未インストール"; fi
    if brew tap 2>/dev/null | grep -qix anomalyco/tap; then brew untap anomalyco/tap; fi
    if ! grep -qix ripgrep "$BASE" && brew list --formula 2>/dev/null | grep -qix ripgrep; then
      if [ -z "$(brew uses --installed ripgrep)" ]; then brew uninstall ripgrep; echo "ripgrep も削除 (導入前に無く、他から使われていない)"; fi
    fi
    rm -rf "$HOME/.config/opencode" "$HOME/.local/share/opencode" "$HOME/.cache/opencode"
    "$HOME/.local/bin/qc" --down >/dev/null 2>&1 || true
    rm -f "$HOME/.local/bin/qc" "$HOME/.local/bin/ocgen"
    rm -rf "$HOME/.local/state/qc"
    echo
    verify || true
    echo
    echo "残りは dotfiles 内のファイルだけ。コミット済みなら:  cd ~/dotfiles && git rm -r bin/qc opencode"
    echo "                                  未コミットなら:  rm -rf ~/dotfiles/bin/qc ~/dotfiles/opencode"
    ;;
  *)
    echo "usage: rollback.sh [snapshot|verify]" >&2; exit 64
    ;;
esac
