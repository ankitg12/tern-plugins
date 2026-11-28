# Link Tools

Window plugin for Tern that routes clicked file links (`origin = "link"`) to the OS default app via `open`, rewrites Slack web URLs (`*.slack.com/archives/...`, `app.slack.com/client/...`, `/team/...`, `/files/...`) to `slack://` deep links for the Slack desktop app, resolves custom `skill://`, `local://`, `omp://` URLs, copies web links on Shift-click, and provides a palette URL picker (`Open URL from focused pane`).

Install with `tern plugin link /path/to/tern-plugins/link-tools` and reload with `tern plugin reload`.

Does not touch `PI_TUI_NATIVE`; omp keeps Tern's native TSP surface renderer active.
