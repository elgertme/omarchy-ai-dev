# Agent providers in T3 Code

Manual setup on the VM, done after the [README](../README.md) steps. No script installs these (Claude Code is installed by hand in part A) or changes provider settings.

Checked on 2026-12-23 against T3 Code 0.1.17 (strings in its server program), Omarchy 4.6.2's menu and vendor documentation. **None of this was tried in the app.** Only Claude Code was installed, so only its flags were checked against local help. Recheck after updates.

## In short

| Provider | In T3 0.1.17 | Install | Sign in |
| --- | --- | --- | --- |
| **Claude Code** (default) | Built in | Install → AI → CLI → Claude Code | `claude` |
| **Codex** | Built in | Install → AI → CLI → Codex | `codex login` (`--device-auth` over SSH) |
| **GitHub Copilot CLI** | Through **ACP Registry** | Install → AI → CLI → GitHub Copilot | `copilot login` |
| Gemini CLI (optional) | **No built-in provider** | `omarchy pkg add gemini-cli` | `gemini` |
| Grok Build (optional) | Built in, but **not the xAI `grok` CLI** | None needed | In T3's provider settings |

## Permissions

T3 has a per-thread access mode. **Full access**, T3's default, already runs Claude Code, Codex and Antigravity without most approval prompts. A more restrictive mode such as **Supervised** brings prompts back. Start there if unsure.

Flags that remove prompts let a mistake or a malicious instruction run unreviewed, with this VM's passwordless sudo and saved sign-ins. Use them only on a disposable, isolated VM.

## Claude Code

- Settings: **Binary path**, **CLAUDE_CONFIG_DIR path**, **Launch arguments**. Leave the paths blank to use `claude`.
- Optional launch argument: `--dangerously-skip-permissions`. T3 0.1.17 reads it and starts sessions in bypass mode, **even for threads set to a more restrictive mode**.
- The [vendor documentation](https://code.claude.com/docs/en/permission-modes) says to use it only in isolated environments without internet access. It is refused when run as root.

## Codex

- Settings: **Binary path**, **CODEX_HOME path**, **Shadow home path**, **Launch arguments**.
- Leave launch arguments empty and use **Full access**.
- The CLI has `--dangerously-bypass-approvals-and-sandbox` ([reference](https://developers.openai.com/codex/cli/reference)). T3 passes launch arguments to `codex app-server`, and **whether that flag works there is unverified**.

## GitHub Copilot CLI

- There is no dedicated provider. Add **ACP Registry**, source **ACP Registry**, registry agent ID `github-copilot-cli`. **Executable override** can point at `copilot`. These are untested.
- The CLI has `--allow-all` (alias `--yolo`) ([reference](https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-command-reference)). **T3's ACP settings offer no field for extra arguments**, so there is no supported way to set it from T3.

## Gemini CLI (optional)

- T3 0.1.17 has **no Gemini CLI provider**. Running it as an ACP **Local command** is unverified.
- Google [moved consumer accounts to Antigravity CLI](https://developers.googleblog.com/an-important-update-transitioning-gemini-cli-to-antigravity-cli/) in June 2026; Gemini CLI remains for paid API keys and enterprise use. T3 has a built-in Antigravity provider (Omarchy: Install → AI → CLI → Antigravity).
- In a terminal, not through T3: `--approval-mode=yolo` ([reference](https://www.geminicli.com/docs/reference/configuration)).

## Grok Build (optional)

- T3's **Grok Build** provider uses the Cursor SDK and a Cursor endpoint, not a local program. Sign in from its provider settings, or supply its API key there. T3 says a paid plan is needed. It has no launch arguments.
- Omarchy's Install → AI → CLI → Grok Build installs the separate xAI `grok` CLI. **T3 0.1.17 has that driver disabled.**
- In a terminal, not through T3: `grok --always-approve` ([reference](https://docs.grok.com/build/cli/reference)).
