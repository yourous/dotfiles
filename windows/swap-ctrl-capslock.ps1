# Ctrl と CapsLock を入れ替える (macOS で使っている Karabiner の swap 相当)。
# レジストリの Scancode Map 方式なので常駐ソフト不要。管理者 PowerShell で実行し、
# サインアウトまたは再起動で反映される。
#
# WSL からの実行例 (UAC の承認が必要):
#   powershell.exe -NoProfile -Command "Start-Process powershell -Verb RunAs -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File','$(wslpath -w ~/dotfiles/windows/swap-ctrl-capslock.ps1)')"
#
# 元に戻す (管理者 PowerShell):
#   Remove-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Keyboard Layout' -Name 'Scancode Map'

# 形式: ヘッダー8バイト + エントリ数(マッピング2件+終端=3) + [CapsLock(0x3A)→LCtrl(0x1D), LCtrl→CapsLock] + 終端
$bytes = [byte[]](
  0x00,0x00,0x00,0x00,
  0x00,0x00,0x00,0x00,
  0x03,0x00,0x00,0x00,
  0x1d,0x00,0x3a,0x00,
  0x3a,0x00,0x1d,0x00,
  0x00,0x00,0x00,0x00
)
New-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Keyboard Layout' `
  -Name 'Scancode Map' -PropertyType Binary -Value $bytes -Force | Out-Null
Write-Output 'Scancode Map を設定しました。サインアウトまたは再起動後に Ctrl と CapsLock が入れ替わります。'
