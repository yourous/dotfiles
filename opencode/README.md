# opencode: WSL の Ollama (qwen38-hauhau:q5) を OpenCode から使う

`qwen` (llmgen chat。画像・動画生成を内包) はそのまま残し、コーディング用の TUI として
OpenCode を **別コマンド `qc`** で起動する。qwen / llmgen / `generate-character-image` スキル /
WSL 側 (Ollama, systemd) は一切変更しない。

## 使い方

```bash
qc                        # 11434 へ SSH トンネル (wsl) を張り、OpenCode を起動。モデルは qwen38-hauhau:q5 固定
qc --up / qc --down       # トンネルを張るだけ / 落とす (自動 down のタイマーも解除)
qc --clear                # 全セッション (会話履歴) とログを消す (OpenCode 停止中のみ)
qc --autodown arm|cancel  # 応答完了 10 分後の自動 down を仕掛ける / 解除する (通常はプラグインが呼ぶ)
```

### 自動 down (10 分)

`plugins/qc-autodown.js` が OpenCode の応答完了 (`session.idle`) で `qc --autodown arm` を呼び、10 分後に
`qc --down` が走る独立プロセスを仕掛ける。次の発言では LLM 呼び出しの直前 (`chat.params`) にタイマーを解除し
`qc --up` でトンネルを張り直すので、落ちた後に話しかけても接続エラーにはならない。
`qc --down` はローカルの ssh を kill するだけで通信不要。回線が切れた場合は ssh 自体が約 90 秒で自滅し、
スリープ中はタイマーが止まって復帰後に発火する。秒数は `QC_AUTODOWN_SEC` で変えられる。

### 最速の入口: シェルモード `!ocgen`

TUI で先頭に `!` を付けると LLM を呼ばずにコマンドだけ実行する (実測: トークン 0、Ollama への要求 0)。

```
!ocgen "Z-Image で白い猫が夏の庭にいる画像を 2 枚" --count 2 --no-restore
```

`--no-restore` で生成後の ComfyUI 再起動と Qwen 先行ロードを省くため、旧 `qwen` と同じ時間構造になる
(次に LLM へ話しかけたときに約 70 秒払う)。依頼文に Z-Image / FLUX と書けばそのモデルが使われる。

OpenCode 内: `/init` でその project に AGENTS.md を作る、Tab で Plan / Build 切替、`/models` でモデル一覧。

## 画像・動画の生成 (`ocgen`)

OpenCode に「白い猫が夏の庭にいる画像を 2 枚作って」のように頼むと、`AGENTS.md` の規則に従って
bash で `ocgen "<依頼文>" --count 2` を 1 回だけ実行する。`ocgen` は `llmgen.py` / `cgen.py` を
サブプロセスで呼ぶだけで、どちらも変更していない。

```bash
ocgen "<依頼文>" [--count N] [--image <path> ...] [--dry-run]
```

1. `llmgen run "<依頼>" --dry-run` でルーターの判断 JSON を得る (質問ならそのまま表示して終了)
2. 登録キャラ → `llmgen image … --dry-run --yes` で jobs.json を作文させ、`cgen.py gen … --no-sheet` を実行 (**コンタクトシートは作らない**)。
   台帳ワークフロー → `cgen.py run --workflow … --count N` (テーマに時刻を付けて依頼ごとに新しいフォルダ)。
   動画・人物登録 → `llmgen video` / `llmgen newchar` に委譲
3. 生成前に Qwen を降ろし、生成後に **ComfyUI を再起動して VRAM を手放させ、Qwen を先にロードしてから戻る**。
   OpenCode は最終報告のためにもう 1 ターン LLM を呼ぶので、これをしないと Ollama のロードが 5 分待って失敗する (2026-10-19 実測 657 秒の主因)

速さの目安: 同じ画質なら `qwen` 方式と同等 (FLUX.2 20 steps 1 枚で約 4.5 分、Z-Image 2 枚で約 2.5 分)。
`qwen` 方式の 94 秒は Steps=2 の低画質だったもので、ルーターの文言を変えない限り再現しない。

## 構成

| パス | 内容 | リンク先 |
|---|---|---|
| `bin/qc` | 起動ラッパー (トンネル + `exec opencode`) | `~/.local/bin/qc` |
| `opencode/AGENTS.md` | OpenCode のグローバル規則 (生成依頼は `ocgen` を 1 回だけ実行) | `~/.config/opencode/AGENTS.md` |
| `opencode/ocgen` | 生成ラッパー (判断 → cgen → ComfyUI 再起動 → Qwen 再ロード) | `~/.local/bin/ocgen` |
| `opencode/plugins/qc-autodown.js` | 応答完了 10 分後の自動 down、LLM 呼び出し前のトンネル保証 | `~/.config/opencode/plugins` (ディレクトリごと) |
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
ln -sfn ~/dotfiles/opencode/ocgen ~/.local/bin/ocgen
ln -sfn ~/dotfiles/opencode/AGENTS.md ~/.config/opencode/AGENTS.md
ln -sfn ~/dotfiles/opencode/plugins ~/.config/opencode/plugins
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
