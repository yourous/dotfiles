# --- Projects 配下での自動ログ化 (devlog 相当) ---
# npm/pnpm/yarn/supabase/cloudflared をラップし、$HOME/Projects 配下でのみ
# 出力を画面に表示しつつ logs/<name>.log にも残す。logs/ はグローバル gitignore で無視。
#
# 各ラッパーは下線始まりのヘルパー関数に依存させず自己完結させている。
# コマンドを上書きする関数だけを復元しヘルパーを捨てる実行環境(エディタの実行ツール等)で、
# 以前の _devlog_run/_devlog_pm_name 方式が "command not found: _devlog_run" となり
# npm 等ごと落ちていたため。共通本体は functions[...] で一度だけ与え重複を避ける。

# npm/pnpm/yarn: `run <script>` なら script 名、なければ第1引数、無ければ自身の名でログ化。
# 本体は $0(関数名)で実体コマンドを呼ぶので 3 つで共有できる。
for _pm in npm pnpm yarn; do
  functions[$_pm]='
    setopt localoptions pipefail
    local n
    if [[ "$1" == "run" && -n "$2" ]]; then n="$2"
    elif [[ -n "$1" ]]; then n="$1"
    else n="$0"
    fi
    if [[ "$PWD" == "$HOME/Projects/"* ]]; then
      mkdir -p logs
      command "$0" "$@" 2>&1 | tee "logs/$n.log"
    else
      command "$0" "$@"
    fi'
done
unset _pm

# supabase: サブコマンド名を付けたログ名(例 supabase-start)で同様にログ化。
functions[supabase]='
  setopt localoptions pipefail
  if [[ "$PWD" == "$HOME/Projects/"* ]]; then
    mkdir -p logs
    command supabase "$@" 2>&1 | tee "logs/supabase${1:+-$1}.log"
  else
    command supabase "$@"
  fi'

functions[cloudflared]='
  setopt localoptions pipefail
  if [[ "$PWD" == "$HOME/Projects/"* ]]; then
    mkdir -p logs
    command cloudflared "$@" 2>&1 | tee "logs/cloudflared.log"
  else
    command cloudflared "$@"
  fi'
