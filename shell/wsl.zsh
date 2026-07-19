# --- WSL (Ubuntu on Windows) 専用設定 ---
# shell/zshrc の OS 判定から WSL のときだけ読み込まれる。
# macOS ではデバイス (APFS) 側が大文字小文字を区別しないのに対し、
# Linux の ext4 は区別するため、シェル操作を Mac と同じ感覚に近づける。
# ※ /mnt/c 以下 (Windows ドライブ) はもともと大文字小文字を区別しない。

# 補完を case-insensitive に: `cd proj<TAB>` で Projects に補完される
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'

# グロブも case-insensitive に: `ls *.md` が README.MD にもマッチする
setopt NO_CASE_GLOB

# macOS の pbcopy / pbpaste 相当 (Windows クリップボード連携)
alias pbcopy='clip.exe'
pbpaste() {
  powershell.exe -NoProfile -Command Get-Clipboard | tr -d '\r'
}

# macOS の open 相当: 引数なしでカレントをエクスプローラーで開き、
# ファイル/URL は Windows 側の既定アプリで開く。wslu (wslview) があれば優先。
open() {
  [ $# -eq 0 ] && set -- .
  if command -v wslview &>/dev/null; then
    wslview "$@"
  else
    explorer.exe "$(wslpath -w "$1")" || true
  fi
}
