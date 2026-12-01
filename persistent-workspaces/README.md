# persistent-workspaces

Tern port of the herdr plugin `ankitg12/herdr-plugins/plugins/persistent-spaces`.

For each workspace (session) in the config:

1. **Pinned root.** A new tab opens in the workspace's root.
2. **Never empty.** When the workspace has 0 tabs (you closed the last one, or
   it starts empty), the plugin opens one tab in the root. So `Ctrl+Shift+T`
   always has a workspace to act in. This check runs on `window_start`,
   `tab_closed` and `focus` (a plugin reload does not re-run `window_start`).
   For a workspace that is not current, it switches there, opens the tab and
   switches back.
3. **Always present.** When no session carries a configured name (never
   created, closed, or renamed), the plugin creates it in its root, then shows
   the workspace you were in. Same triggers as rule 2. A renamed session
   therefore gets its pinned name back as a new session.

4. **Only configured workspaces survive a Tern start.** On `window_start` the
   plugin closes every unlocked session whose name is not in the config
   (switching to a configured one first). The daemon keeps sessions after a
   window closes, so they go at the next Tern start. An empty or unreadable
   config prunes nothing. Lock a session (`cx.sessions:lock`) to keep it.

A workspace that is not in the config keeps Tern's built-in `new_tab` behaviour
until the next Tern start removes it.

## Config

`~/.config/tern/persistent-workspaces.json` (per machine, because paths differ):

```json
{
  "workspaces": [
    { "name": "jeeves", "root": "~/agents/jeeves" },
    { "name": "home",   "root": "~" }
  ]
}
```

Optional `command`: a shell command line for the tab that refills an empty workspace, for example a
persistent agent. The new tab runs the command in `root`; `Ctrl+Shift+T` still opens a plain shell.

```json
    { "name": "zero", "root": "~/agent-zero/work",
      "command": "~/repos/github.com/ankitg12/agent-commons/agent-zero/launch-omp.sh" }
```

- `name` is the exact workspace name in the Tern sidebar (case-sensitive).
- `root` may start with `~`.
- An array, not an object, because `tern.json.decode` loses object member order
  and a later version will use the order for the sidebar.
- The plugin reads the file at every new tab. An edit applies at once.
- A bad file or a missing root shows a toast, and the built-in new tab runs.

## Install

```sh
ghq get ankitg12/tern-plugins
tern plugin link ~/repos/github.com/ankitg12/tern-plugins/persistent-workspaces
tern plugin list   # expect: persistent-workspaces 0.1.0 ... window  ready
```

## How it works

`tern.override("new_tab", fn)` in the window half covers the built-in `new_tab`
action (key `Ctrl+Shift+T`, tab-bar `+`). Tern skips overrides when a plugin
calls `cx.layout:new_tab` directly (`tern.d.luau:1617`), so the `+` in
`rezhajulio/workspaces-sidebar` 0.1.8 opens tabs at its own cwd; on lx01 that
`+` is patched locally to call `cx:action("new_tab")`. Splits keep Tern's
built-in cwd.

To test, press `Ctrl+Shift+T`. `tern ctl run new_tab` types the text `new_tab`
into the focused pane (seen 2026-10-27, Tern 0.9.5).

## Not yet ported from herdr persistent-spaces

- Lock pinned workspaces against an accidental close (`cx.sessions:lock`).
  Lower value now that an empty pinned workspace refills itself.
- Sidebar order from the array order.
