# WezTerm configuration

Leader is **Ctrl+/**, then release and press the next key within one second.
Preferences live in `globals.toml`; theme, font, and padding changes save there
and reload all windows. Defaults: Afterglow (Gogh), FiraCode Nerd Font, 13pt, no padding.

| Keys | Action |
| --- | --- |
| Leader+s or m | All themes, fzf with live palette preview |
| Leader+Shift+S or Shift+M | Curated themes, same preview |
| Leader+d | Toggle remembered dark/light themes |
| Leader+Shift+F | Choose an installed Nerd Font |
| Leader+Shift+P | Toggle padding between 0 and 10 |
| Leader+t / Ctrl+Alt+Shift+T | Toggle single-tab bar visibility |
| Leader+p | Project picker (`~/dev`, `~/dev/gamez`) |
| Leader+f | Workspace picker |
| Leader+r | Rename tab |
| Leader+w | Close pane with confirmation |
| Leader+u | Select and open an HTTP(S) URL |
| Leader+y | Copy pane text, including scrollback |
| Leader+Shift+T | Type today's date |
| Leader+n / e | Search Nerd Font icons / emoji and copy to clipboard |
| Leader+a / o | Save / open a tab bookmark |
| Ctrl+Shift+T | New tab in current directory |
| Ctrl+Shift+D / Ctrl+Alt+Shift+D | Split right / down |
| Ctrl+Shift+Z | Zoom pane |
| Ctrl+Shift+Y | Copy last command's output |
| Ctrl+Shift+W | Close current pane with confirmation |
| Ctrl+Alt+N | Alternate Ayu Light and DanQing themes, saving the selection |
| Alt+1…9 / Alt+[ / Alt+] | Select tab / previous tab / next tab |
| Ctrl+Shift+Space | QuickSelect URLs, emails, identifiers, files, quoted text |
| Ctrl+Shift+R | Standard WezTerm config reload |

On macOS the direct Ctrl+Shift shortcuts above use Cmd; output-copy and pane-close
use Cmd+Shift, and split-down uses Cmd+Shift+D. Leader bindings are unchanged.
Pane resizing and font-size shortcuts retain WezTerm's defaults.

## Theme picker

Requires `python3` and `fzf` on the local GUI host (`~/.fzf/bin/fzf` is also detected
when the desktop PATH does not include it). The picker opens in a
zoomed bottom split on that host, including when the original pane is remote.
Type to search, move with arrows or Ctrl+J/K, **Enter** to save, **Esc** to cancel.
The preview shows each theme's foreground/background, ANSI palette, and sample code.
The split exits when the picker finishes. Only an accepted result is applied.
Without those dependencies (or on the Windows frontend), a native fuzzy picker
is used. Picking a light theme also selects a heavier font weight for contrast.

## Tabs, status, and local data

Tabs are colored by working directory, with active and hover shading and separate
dark/light palettes. A single tab is hidden by default. The status shows CWD and
Git branch on the left, weather, battery (when present), and a clock on the right.
Git branches are cached for ten seconds; Git lookup is local-domain only.
Weather retains the existing ten-minute refresh interval.

`local_config.lua` is machine-specific, e.g. `return { location = "your city or ZIP" }`.
Bookmarks live in `tab_bookmarks.json` beside this config; each includes a CWD and
domain so remote paths reopen in the right domain. A matching name replaces a
bookmark. Both files are excluded from chezmoi. Live changes to `globals.toml`
remain local until explicitly synced back to chezmoi.

Command-output copying and triple-click semantic selection require OSC 133 shell
integration. Zsh sources the installed `/etc/profile.d/wezterm.sh` when running in
WezTerm; start a new shell after updating `.zshrc`. The picker copies characters
without inserting them into the active command line.

## Files and deployment

`wezterm.lua` loads `appearance.lua`, `keys.lua`, `tabs.lua`, `status.lua`, and
`hyperlinks.lua`. Supporting modules are `features.lua`, `colors.lua`, `fonts.lua`,
`helpers.lua`, `characters.lua`, and `weather.lua`. `scripts/scheme_picker.py`
implements the preview. Legacy `docker.lua` and `theme_rotator.lua` remain available.

Chezmoi source: `~/.local/share/chezmoi/dot_config/wezterm/`.
The `run_onchange_deploy-wezterm.sh.tmpl` hook copies the managed modules and
assets to the existing Windows destination when `/mnt/c` is mounted. It leaves
Windows-local `local_config.lua` and bookmarks alone.

Emoji names and sequences in `emoji.json` come from Unicode's fully-qualified
entries in [emoji-test.txt](https://unicode.org/Public/emoji/latest/emoji-test.txt)
(Emoji 17.0), under the accompanying [Unicode license](UNICODE-LICENSE.txt).

Nerd Font names in `nerdfont_names.json` come from [WezTerm's glyph map](https://github.com/wezterm/wezterm/blob/main/wezterm-char-props/src/nerdfonts_data.rs),
under the accompanying [MIT license](WEZTERM-LICENSE.md). The picker filters them
against the running WezTerm version's glyph lookup.
