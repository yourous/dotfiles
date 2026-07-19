#!/usr/bin/env bash
# Claude Code の Notification hook。実行時に OS を判定して通知方法を切り替える
# 単一スクリプトなので、クローン先のデバイスごとに生成し直す必要がない。
#   macOS : 音が出せる状態ならセッション固有のサウンド、ミュート時はバナー通知
#   WSL   : powershell.exe 経由で Windows トースト通知
#   Linux : notify-send があればデスクトップ通知、なければ何もしない
# settings.json からは `bash ~/.claude/hooks/notify.sh` の 1 行で全マシン共通に呼ばれる。

# セッション ID からマシン非依存のインデックスを作り、音や絵文字を安定して割り当てる
I=$(printf "%s" "${CLAUDE_CODE_SESSION_ID:-}" | cksum | cut -d" " -f1)
D=$(basename "$PWD")
B=$(git -C "$PWD" branch --show-current 2>/dev/null)

pick() { shift $(( I % $# )); printf "%s" "$1"; }

case "$(uname -s)" in
  Darwin)
    VM=$(osascript -e "set s to (get volume settings)" \
                   -e 'return (output volume of s as string) & "|" & (output muted of s as string)' 2>/dev/null)
    V=${VM%|*}
    M=${VM#*|}
    if [ "$V" = "0" ] || [ "$M" = "true" ]; then
      E=$(pick 🟤 🟠 🟡 🟢 🔵 🟣)
      osascript -e "display notification \"$E Claude needs input\" with title \"$D\" subtitle \"${B:-no branch}\"" 2>/dev/null
    else
      S=$(pick Glass Ping Purr Submarine Funk Blow)
      afplay "/System/Library/Sounds/$S.aiff" 2>/dev/null
    fi
    ;;
  Linux)
    if grep -qi microsoft /proc/version 2>/dev/null || [ -n "${WSL_DISTRO_NAME:-}" ]; then
      E=$(pick 🟤 🟠 🟡 🟢 🔵 🟣)
      # PowerShell の文字列リテラル内で ' を '' にエスケープする
      T="$D (${B:-no branch})"; T=${T//\'/\'\'}
      # トースト表示の前提 (2 点):
      #  1) AppUserModelID を HKCU に登録しないと Show() が成功してもバナーが出ない
      #     (管理者権限は不要・冪等に登録)。
      #  2) PowerShell へは -EncodedCommand (UTF-16LE base64) で渡す。
      #     `powershell.exe -Command -` (stdin) 方式は WSL 環境で実行されないことがあるため。
      ps_script="\$AppId = 'Claude Code'
\$reg = 'HKCU:\\Software\\Classes\\AppUserModelId\\' + \$AppId
if (-not (Test-Path \$reg)) { New-Item -Path \$reg -Force | Out-Null }
New-ItemProperty -Path \$reg -Name 'DisplayName' -Value 'Claude Code' -PropertyType String -Force | Out-Null
\$null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
\$xml = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
\$texts = \$xml.GetElementsByTagName('text')
\$null = \$texts.Item(0).AppendChild(\$xml.CreateTextNode('$T'))
\$null = \$texts.Item(1).AppendChild(\$xml.CreateTextNode('$E Claude needs input'))
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier(\$AppId).Show([Windows.UI.Notifications.ToastNotification]::new(\$xml))"
      enc=$(printf '%s' "$ps_script" | iconv -f UTF-8 -t UTF-16LE | base64 | tr -d '\n')
      powershell.exe -NoProfile -EncodedCommand "$enc" >/dev/null 2>&1
    elif command -v notify-send >/dev/null 2>&1; then
      E=$(pick 🟤 🟠 🟡 🟢 🔵 🟣)
      notify-send "$D (${B:-no branch})" "$E Claude needs input" 2>/dev/null
    fi
    ;;
esac
exit 0
