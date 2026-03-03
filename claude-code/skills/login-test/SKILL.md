---
name: login-test
description: Automate sign-in flow using Chrome DevTools Protocol
argument-hint: [email] [password]
allowed-tools: Bash(python3:*), Bash(/Applications/Google\ Chrome\ Dev.app/Contents/MacOS/Google\ Chrome\ Dev:*), Bash(rm:*), Bash(open:*), Read(/Users/fuga/.claude/skills/login-test/*)
---

# Login Test

Automate the Comimaru sign-in flow using `signin_automation.py` via Chrome DevTools Protocol.

Parse `$ARGUMENTS` as `<email> <password>`. If not provided, use these defaults:
- email: `test@example.com`
- password: `hogehoge39`

## Steps

1. **Launch Chrome** — Run in background:
   ```
   /Applications/Google\ Chrome\ Dev.app/Contents/MacOS/Google\ Chrome\ Dev --user-data-dir=/tmp/claude-login-test --no-first-run --remote-debugging-port=9222 --remote-allow-origins=* http://local.comimaru.com/sign-in
   ```

2. **Run automation script** — Execute:
   ```
   python3 /Users/fuga/.claude/skills/login-test/signin_automation.py <email> <password>
   ```
   The script automatically opens the screenshot in Preview and deletes it when done.

3. **Report** — Report success or failure based on the script's exit code and output.

> **Important:** Never write any scripts or files into the project directory. Use `/tmp/` for all temporary files and clean them up when done.
