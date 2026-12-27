# dotfiles

**Fedora 44 · niri · Noctalia** — my personal Linux desktop: the scrollable-tiling
[niri](https://github.com/YaLTeR/niri) compositor with the
[Noctalia](https://github.com/noctalia-dev/noctalia) shell, plus kitty, rofi,
fastfetch, btop and a few small helper scripts.

Everything is installed by one script (`install.sh`) that symlinks the configs
into place, backs up whatever it replaces, and enables a daily systemd timer that
commits and pushes changes.

## Preview

<!-- Add a desktop screenshot here:
     ![Desktop](assets/preview.png)
     (put the image in assets/ first) -->

## What I use

| Layer | Choice |
| --- | --- |
| OS | Fedora Linux 44 (Workstation) |
| Compositor | niri 26.04 — scrollable tiling, Wayland |
| Desktop shell | Noctalia v5.4.1 — bar, launcher, notifications, lock screen, theming |
| Terminal | kitty 0.47 |
| Launcher | rofi (`drun`) |
| System info / monitor | fastfetch, btop |
| Idle / lock | swayidle → `lock.sh` (Noctalia lock) |
| Clipboard | wl-clipboard + cliphist, toggled/cleared from niri keybinds |
| Floating windows | `niri-focus-shove` — docks floats in a bottom-right deck when the column scrolls |
| Theme | custom Noctalia palette **Rofi Muted Red**; wallpapers in `Pictures/Wallpapers/boring-aah-landscape` |
| Config sync | symlink installer + daily systemd user timer (see [Auto-sync](#daily-auto-sync)) |

## Keybindings

`Mod` is Super. A selection — `Mod+Shift+Slash` opens niri's full hotkey overlay,
and the complete list lives in [`home/.config/niri/config.kdl`](home/.config/niri/config.kdl).

| Keys | Action |
| --- | --- |
| `Mod+A` / `Mod+Space` / `Mod+Slash` | App launcher (rofi) |
| `Mod+T` / `Mod+Return` | Terminal (kitty) |
| `Mod+E` | File manager (nautilus) |
| `Mod+B` | Browser (Zen, via flatpak) |
| `Mod+S` | Noctalia control center |
| `Mod+V` / `Mod+N` | Noctalia clipboard panel |
| `Mod+Shift+V` | Wipe clipboard history |
| `Alt+Tab` | Noctalia window switcher (hold) |
| `Mod+Shift+T` | Wallpaper picker |
| `Mod+Shift+Comma` | Noctalia settings |
| `Mod+H` / `Mod+L` | Focus column left / right — also parks floating windows |
| `Mod+Shift+H` / `Mod+Shift+L` | Move column left / right |
| `Mod+J` / `Mod+K` | Workspace down / up |
| `Mod+1…9` | Focus workspace |
| `Mod+Z` / `Mod+Q` | Toggle floating / close window |
| `Mod+Grave` | Overview |
| `Mod+Escape` | Lock screen |
| `Mod+Shift+E` | Quit niri |
| `Print` / `Mod+P` | Screenshot (region; `Ctrl+Print` full screen, `Alt+Print` window) |

## Repository layout

```
dotfiles/
├── install.sh          # dependency check, symlink installer, backups, enables systemd units
├── sync.sh             # commit + push tracked changes (run daily by dotfiles-sync.timer)
├── home/               # mirrors $HOME — every file here is linked into place
│   ├── .config/
│   │   ├── niri/config.kdl
│   │   ├── noctalia/config.toml + palettes/
│   │   ├── kitty/kitty.conf
│   │   ├── rofi/config.rasi
│   │   ├── fastfetch/, btop/
│   │   ├── gtk-3.0/, gtk-4.0/
│   │   └── systemd/user/       # swayidle.service, dotfiles-sync.{service,timer}
│   ├── .local/bin/             # lock.sh, record.sh, polkit_start.sh, clipboard_menu.sh, niri-focus-shove
│   └── Pictures/Wallpapers/boring-aah-landscape/
└── README.md
```

## Requirements

`install.sh` **checks** for these and stops if any is missing (it does not install
packages):

| Needed | For |
| --- | --- |
| `niri`, `noctalia`, `kitty`, `rofi` | required — checked by the installer |
| `swayidle` | lock on sleep (`swayidle.service`) |
| `wl-paste` (wl-clipboard) + `cliphist` | clipboard history watchers and the wipe helper |
| `fastfetch`, `btop` | configs included for them |
| `wl-screenrec` | default recorder in `record.sh` |
| `mate-polkit` | polkit agent started by `polkit_start.sh` |
| JetBrainsMono NF (and the fonts named in kitty/rofi) | UI + terminal fonts |

Also referenced by keybinds: `nautilus`, `flatpak` Zen Browser, `hex` (dictation),
`gnome-calculator`. Noctalia v5 is installed from its own docs.

## Install

```bash
git clone https://github.com/ItsNotArjun/dotfiles ~/dotfiles
~/dotfiles/install.sh --dry-run     # see what would happen
~/dotfiles/install.sh
```

The installer:

- links every file under `home/` into `~/.config`, `~/.local/bin`,
  `~/Pictures/Wallpapers` … (symlinks, so edits in place are tracked by git);
- backs up anything it replaces to `~/.dotfiles-backup/<timestamp>/`;
- renders `~/.config/noctalia/config.toml` as a real file, substituting `{{HOME}}`
  (used for wallpaper paths) with your home directory;
- creates an empty `~/.config/niri/noctalia.kdl` so niri starts before Noctalia's
  first run;
- enables `swayidle.service` and `dotfiles-sync.timer` (systemd `--user`).

| Flag | What it does |
| --- | --- |
| `--copy` | copy files instead of symlinking |
| `--dest DIR` | install into `DIR` instead of `$HOME` (testing) |
| `--dry-run` | print what would happen, change nothing |
| `--no-deps` | skip the dependency check |

Re-running it is safe and idempotent. A log out / niri restart picks up the new
config; `niri validate -c ~/.config/niri/config.kdl` checks it without touching
the running session.

## Notes

- **Noctalia-generated files are not tracked** — they are written by Noctalia's
  template processor when it starts with a palette: `niri/noctalia.kdl`,
  `kitty/themes/noctalia.conf`, `gtk-3.0/noctalia.css`, `gtk-4.0/noctalia.css`,
  `btop/themes/noctalia.theme`. Don't hand-edit those; change the palette in
  Noctalia instead.
- **`noctalia/config.toml` is a rendered copy**, not a symlink, so changes
  Noctalia makes to it are not reflected in this repo automatically.
- **Symlinks + rename-saves:** apps that save by replacing the file (some
  editors, `sed -i`) turn the symlink into a regular file. If a config stops
  showing up in `git diff`, re-run `install.sh`.
- **Personal bits are left out:** the campus-WiFi login script and its
  `wifi-login` systemd units. niri's startup list and `Mod+W` still mention it,
  guarded with `[ -x … ]`, so they are a no-op when the script is absent.
- `rofi-calc` (needs a rofi plugin under `~/.local/lib/rofi`) and
  `lockscreen-solid.png` are also not included.

## Daily auto-sync

`dotfiles-sync.timer` runs `sync.sh` once a day (`OnCalendar=daily`, ±10 min
delay, `Persistent=true` so a missed run fires after boot):

- `git add -u` — tracked files only; new untracked files are never added
  automatically;
- commits anything staged as `auto: sync config <date>`;
- pushes to `origin` when local is ahead (this also retries earlier failed
  pushes). Does nothing when there are no changes.

```bash
systemctl --user list-timers dotfiles-sync.timer   # next run
systemctl --user start dotfiles-sync.service       # run now
journalctl --user -u dotfiles-sync.service -n 20   # what happened
~/dotfiles/sync.sh                                 # or run by hand
```

The timer's `ExecStart` is `%h/dotfiles/sync.sh`, so the repo must stay at
`~/dotfiles`. If the remote moved ahead (pushed from elsewhere) the push is
rejected until you `git pull --rebase` once.

## Restoring a backup

```bash
# put back the files that were there before install.sh ran
cp -a ~/.dotfiles-backup/<timestamp>/. ~/
```

## Credits

- [niri](https://github.com/YaLTeR/niri) by Ivan Molodetskikh and
  [Noctalia](https://github.com/noctalia-dev/noctalia) — the compositor and shell
  this setup is built around.
- Configs, helper scripts and the `swayidle`/polkit setup started from
  [hakuimaku/hakuspace](https://github.com/hakuimaku/hakuspace) and were adapted
  to Noctalia; `hakufetch.txt` comes from the same place.
