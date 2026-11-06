# Link Tools

New Tern panes use omp's classic terminal renderer so Tern can detect and open URLs in command and tool output. The plugin sets `PI_TUI_NATIVE=0` for new pane processes; existing panes keep their environment. Other Tern native surfaces remain enabled.

Install with `tern plugin link /path/to/tern-plugins/link-tools`. Start a new pane to apply it. To use omp's native surface in one shell, run `PI_TUI_NATIVE=1 omp`.

The window plugin also routes recognized links and provides a URL picker. It cannot add link detection to existing native surface output.
