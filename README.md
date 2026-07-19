# dotfiles

macOS と Windows (WSL2 Ubuntu) で共有する開発環境設定。
実体はすべてこのリポジトリに置き、各マシンへはシンボリックリンクで反映する。
OS 差分はファイルの生成し分けではなく、**実行時の OS 判定**で吸収する
（`claude-code/hooks/notify.sh` と `shell/zshrc` 参照）。

## 構成

| パス | 内容 | リンク先 |
|---|---|---|
| `claude-code/CLAUDE.md` | Claude Code グローバル指示 | `~/.claude/CLAUDE.md` |
| `claude-code/settings.json` | permissions / hooks / プラグイン等 | `~/.claude/settings.json` |
| `claude-code/hooks/` | `inject-path-rule.mjs`, `notify.sh` (OS 判定通知) | `~/.claude/hooks` |
| `claude-code/rules/` | コーディング規約 | `~/.claude/rules` |
| `claude-code/skills/` | カスタムスキル | `~/.claude/skills` |
| `claude-code/mcp-servers.json` | MCP 登録用テンプレート (下記参照) | リンクしない |
| `shell/zshrc` | 共有 zsh 設定 (OS 判定で `wsl.zsh` を追加読込) | `~/.zshrc` から source |
| `shell/autolog.zsh` | `~/Projects` 配下の npm 等自動ログ化 | 同上 |
| `shell/wsl.zsh` | WSL 専用: case-insensitive 補完/グロブ, pbcopy/pbpaste/open | 同上 |
| `bin/devlog` | 任意コマンドのログ化ラッパー | `~/.local/bin/devlog` |
| `git/ignore` | グローバル gitignore (`logs/` 等) | `~/.config/git/ignore` |
| `windows/swap-ctrl-capslock.ps1` | Ctrl⇄CapsLock 入れ替え (レジストリ) | 手動実行 (下記) |

## 新しいマシンのセットアップ (WSL2 Ubuntu)

WSL2 のみ対応 (WSL1 は Claude Code 非対応)。Ubuntu 内で:

```bash
# 1. 前提ツール
sudo apt update && sudo apt install -y zsh git direnv zsh-autosuggestions fzf
#    Node.js (nvm 推奨) : https://github.com/nvm-sh/nvm
#    uv (serena MCP 用) : https://docs.astral.sh/uv/
#    gh (任意)          : https://github.com/cli/cli

# 2. Claude Code (公式ネイティブインストーラー)
curl -fsSL https://claude.ai/install.sh | bash

# 3. dotfiles を反映
git clone https://github.com/yourous/dotfiles ~/dotfiles
bash ~/dotfiles/setup.sh

# 4. zsh をログインシェルに
chsh -s "$(command -v zsh)"

# 5. Claude Code へログイン (認証情報はマシン間でコピーしない)
claude
```

初回起動後、Claude Code 内で:

```
/plugin install context7@claude-plugins-official
/plugin install stripe@claude-plugins-official
```

(`settings.json` の `enabledPlugins` は有効/無効の記録であり、自動インストールはされない)

## MCP サーバー

ユーザースコープ MCP の実体は `~/.claude.json` にあり、ファイル配置では登録できないため
`claude mcp add-json --scope user` で登録する。`setup.sh` は chrome-devtools のみ自動登録する。
必要に応じて `claude-code/mcp-servers.json` の定義から追加登録する:

```bash
# ローカル Supabase の Postgres (プロジェクトで Supabase 起動が前提)
claude mcp add-json --scope user postgres '{"type":"stdio","command":"npx","args":["-y","@modelcontextprotocol/server-postgres","postgresql://postgres:postgres@localhost:54322/postgres"],"env":{}}'

# serena (uv が必要)
claude mcp add-json --scope user serena '{"type":"stdio","command":"uvx","args":["--from","git+https://github.com/oraios/serena","serena","start-mcp-server","--context","ide-assistant","--project","."],"env":{}}'
```

context7 はプラグイン版と重複するため通常は登録不要。

### WSL の注意点

- chrome-devtools MCP は WSL 内から Windows 側 Chrome への接続に追加設定が必要
  (WSL 内に Chrome を入れるか、Windows 側 Chrome をリモートデバッグポート付きで起動する)
- postgres MCP の接続先はローカル Supabase の既定値 (localhost:54322)

## シェルについて

両マシンともログインシェルは zsh を前提とする (`shell/*.zsh` は zsh 専用)。
`setup.sh` / `bin/devlog` / `claude-code/hooks/notify.sh` は bash スクリプトだが、
shebang または明示的な `bash` 呼び出しで実行されるためログインシェルに依存しない。
いずれも zsh から直接実行しても動くことを確認済み。

## OS ごとの挙動差分 (実行時判定)

- **通知** (`claude-code/hooks/notify.sh`):
  macOS はサウンド/バナー、WSL は Windows トースト、他の Linux は notify-send
- **シェル** (`shell/wsl.zsh`, WSL のみ読込):
  - macOS (APFS) はファイル名の大文字小文字を区別しないが ext4 は区別するため、
    zsh の補完とグロブを case-insensitive 化して操作感を揃える
    (ファイルシステム自体は変わらない。`/mnt/c` はもともと区別しない)
  - `pbcopy` / `pbpaste` / `open` を Windows 連携で提供
- **fzf** (`shell/zshrc`): Ctrl+R の fuzzy 履歴検索。macOS は `~/.fzf.zsh`、
  Ubuntu は `fzf --zsh` (0.48+) → apt 配布の key-bindings の順で読み込む

## Windows 本体設定: Ctrl⇄CapsLock 入れ替え

macOS の Karabiner による swap と同等の設定。WSL からレジストリ (Scancode Map) を書く:

```bash
powershell.exe -NoProfile -Command "Start-Process powershell -Verb RunAs -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File','$(wslpath -w ~/dotfiles/windows/swap-ctrl-capslock.ps1)')"
```

UAC ダイアログで「はい」を選び、サインアウトまたは再起動で反映される。
元に戻す方法はスクリプト内のコメント参照。
