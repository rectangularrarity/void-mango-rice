# void-mango-rice

My Void Linux desktop: [mango](https://github.com/DreamMaoMao/mango) (wlroots
compositor), [Noctalia](https://github.com/noctalia-dev/noctalia) shell, fuzzel,
alacritty, cava and btop — all themed from one wallpaper with a warm olive /
dark palette.

Tested on **Void Linux** with `mangowc` 0.18.x. The install script copies files
into `$HOME`, backs up whatever it replaces, and can be re-run safely.

![Desktop](screenshots/desktop.png)

## What's inside

| Path | What it is |
| --- | --- |
| `config/mango/` | mango config (blur, shadows, rounded corners, animations, keybinds) + hotkey overlay |
| `config/fuzzel/` | launcher theme matching the palette |
| `config/alacritty/` | terminal config + Noctalia color theme |
| `config/cava/` | visualizer config, themes and shaders |
| `config/btop/` | btop config + theme |
| `localstate/noctalia/` | Noctalia settings (bar, dock, theme, wallpaper) |
| `pictures/Ned/` | wallpapers (the rice is themed from `Ned-Forest-4K.png`) |
| `screenshots/` | desktop screenshot used in this README |
| `packages.txt` | Void packages used by the rice |
| `install.sh` | installer / uninstaller |

## Install

```sh
git clone https://github.com/YOURNAME/void-mango-rice.git
cd void-mango-rice
./install.sh --packages   # first time: installs packages + configs (asks for sudo)
./install.sh              # later: refresh configs only
```

Preview without changing anything:

```sh
./install.sh --dry-run
```

Then **log out and back in** (or reboot) so mango reloads.

What the script does:

1. Installs the packages in `packages.txt` with `xbps-install -Sy` (`--packages`).
2. Backs up each existing config to `~/.rice-backup-<timestamp>/`.
3. Copies the rice into place, replacing `@HOME@` with your real `$HOME`
   (mango and Noctalia need absolute paths).
4. Makes the helper scripts executable and validates the fuzzel config.

Every path it installs is recorded in
`~/.local/state/void-mango-rice/managed.txt`. Re-running is safe: unchanged
files are skipped, and if you edited an installed file it is backed up before
being replaced. Use `--force` to skip the backup.

Remove it again (backups are kept):

```sh
./install.sh --uninstall
```

## Keybinds

`Super` is the main modifier; `Super + Shift + /` shows the full overlay.

| Keys | Action |
| --- | --- |
| `Super + T` | terminal (alacritty) |
| `Super + D` / `Alt + Space` | launcher (fuzzel) |
| `Super + Space` | Noctalia launcher |
| `Super + Q` | close window |
| `Super + Shift + E` | exit mango |
| `Super + HJKL` / arrows | focus window |
| `Super + Ctrl + HJKL` | move window |
| `Super + 1..9` | switch workspace |
| `Super + Ctrl + 1..9` | move window to workspace |
| `Super + F` / `Shift + F` | maximize / fullscreen |
| `Super + V` | toggle floating |
| `Super + W` | cycle layout (dwindle, scroller, tile, monocle) |
| `Super + O` | overview |
| `Print` | screenshot (region) |
| `Super + Alt + L` | lock |
| `Super + Ctrl + P/B/E` | power mode: performance / balanced / battery |

## Optional extras

These are referenced by the config but are not Void packages:

- **mplug** — personal daemon. `config/mango/scripts/autostart.sh` starts it only
  if `mplug` is on `PATH`, so its absence is not an error.
- **firefox** — bound to `Super + B`.
- **gif-launcher** — the window rules at the bottom of `config.conf` only match
  if that app is installed; harmless otherwise.
- **cpupower** — the power keybinds call `sudo cpupower`. To avoid a password
  prompt, add to `/etc/sudoers.d/cpupower`:

  ```sudoers
  %wheel ALL=(ALL) NOPASSWD: /usr/bin/cpupower
  ```

## Theming

Noctalia generates the alacritty/cava/btop colors from the wallpaper. The mango
border colors live at the top of `config/mango/config.conf`:

```ini
root_color=0x1a1712ff
border_color=0x3c3628ff
focus_color=0xc1c18bff
```

Change the wallpaper in Noctalia (bar → wallpaper widget) and re-run
`./install.sh` only if you changed the files in this repo.

## Notes

- `config/mango/config.conf` is a copy with `@HOME@` placeholders, not a
  symlink, because mango needs absolute paths.
- Backups are never deleted automatically. Remove `~/.rice-backup-*` when you no
  longer need them.

## License

MIT — see [LICENSE](LICENSE).
