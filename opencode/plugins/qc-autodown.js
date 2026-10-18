// qc-autodown: OpenCode の応答完了 (session.idle) の QC_AUTODOWN_SEC 秒後 (既定 600) に `qc --down` でトンネルを落とす。
// 次の LLM 呼び出しの直前 (chat.params) にタイマーを解除し、トンネルを張り直す (qc --up は冪等)。
// タイマーは `qc --autodown arm` が切り離した独立プロセスなので、TUI を閉じても `opencode run` でも動く。
// 置き場: ~/dotfiles/opencode/plugins/ (→ ~/.config/opencode/plugins/ にディレクトリごとリンク)
const QC = `${process.env.HOME}/.local/bin/qc`

export const QcAutodown = async ({ $ }) => ({
  "chat.params": async () => {
    await $`${QC} --autodown cancel`.quiet().nothrow()
    await $`${QC} --up`.quiet().nothrow()
  },
  event: async ({ event }) => {
    if (event.type === "session.idle") await $`${QC} --autodown arm`.quiet().nothrow()
  },
})
