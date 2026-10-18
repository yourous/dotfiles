# opencode: WSL の Ollama (qwen38-hauhau:q5) を OpenCode から使う

`qwen` (llmgen chat。画像・動画生成を内包) はそのまま残し、コーディング用の TUI として
OpenCode を **別コマンド `qc`** で起動する。qwen / llmgen / `generate-character-image` スキル /
WSL 側 (Ollama, systemd) は一切変更しない。

## 使い方

```bash
qc            # 11434 へ SSH トンネル (wsl) を張り、OpenCode を起動。モデルは qwen38-hauhau:q5 固定
qc --down     # 常駐トンネルを落とす
```

OpenCode 内: `/init` でその project に AGENTS.md を作る、Tab で Plan / Build 切替、`/models` でモデル一覧。

## 構成

| パス | 内容 | リンク先 |
|---|---|---|
| `bin/qc` | 起動ラッパー (トンネル + `exec opencode`) | `~/.local/bin/qc` |
| `opencode/opencode.json` | provider `ollama` (`@ai-sdk/openai-compatible`, `http://127.0.0.1:11434/v1`)、既定モデル、`enabled_providers` | `~/.config/opencode/opencode.json` |
| `opencode/rollback.sh` | `snapshot` / `verify` / 導入前へ戻す | リンクしない |
| `opencode/baseline.txt` | 導入前の指紋 (`rollback.sh snapshot` の出力) | リンクしない |

接続経路: Ollama は WSL の `127.0.0.1:11434` にしか bind していない (`OLLAMA_HOST=127.0.0.1:11434`)。
`qc` が `ssh -f -N -L 11434:127.0.0.1:11434 wsl` を張り、OpenCode は Mac の `127.0.0.1:11434/v1` を叩く。
コンテキスト長は WSL 側 `OLLAMA_CONTEXT_LENGTH=32768` がそのまま使われる (OpenAI 互換 API では `num_ctx` を渡せない)。
`opencode.json` の `limit.context` はこれに合わせてある。

## セットアップ (手動。setup.sh には未統合)

```bash
brew install anomalyco/tap/opencode
mkdir -p ~/.config/opencode
ln -sfn ~/dotfiles/opencode/opencode.json ~/.config/opencode/opencode.json
ln -sfn ~/dotfiles/bin/qc ~/.local/bin/qc
```

## 導入前に戻す

```bash
~/dotfiles/opencode/rollback.sh          # 確認プロンプト → 追加物を削除 → baseline と diff
cd ~/dotfiles && git rm -r bin/qc opencode   # コミット済みの場合 (未コミットなら rm -rf)
```

`rollback.sh verify` はいつでも実行でき、qwen 関連ファイルの sha256・`~/.local/bin`・brew・WSL の
モデル登録が導入前と同じかを diff で示す。

残るのは brew が依存として **更新** した `pcre2` (10.47_1 → 10.49) だけ。導入前から入っていた formula の
バージョン更新なので rollback では戻さない (必要なら `brew` で個別に扱う)。

導入したバージョン: tap の `opencode` 1.19.3 (2026-10-19)。homebrew-core の `opencode` は 2.0.x 系で、
tap には `opencode-v2` もある。docs の推奨は `anomalyco/tap/opencode`。

## 調整の余地 (未検証)

- thinking (既定 medium) が遅ければ `provider.ollama.models."qwen38-hauhau:q5".options.reasoningEffort` に `"low"` を試す
  (Ollama の `/v1` は `reasoning_effort` を受けるが、`@ai-sdk/openai-compatible` が転送するかは実機確認が必要)
- 実測 (2026-10-19, `opencode run` の最初の 1 ターン): プロンプトは **14,265 トークン** (OpenCode のシステムプロンプト + ツール定義) で、
  32,768 の約 44% を会話前に使う。生成は約 117 tok/s (MTP ドラフト採択率 0.65)、モデルのロード込みで 36 秒
- 32k では OpenCode のシステムプロンプト込みで窮屈な場合、WSL に派生モデル
  (`FROM qwen38-hauhau:q5` + `PARAMETER num_ctx 65536`) を **追加** する。元モデルは触らず `ollama rm` で戻せる
