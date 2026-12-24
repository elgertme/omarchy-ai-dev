# Standard appearance

| Setting | Value |
| --- | --- |
| Theme | Tokyo Night (`tokyo-night`), built in |
| Wallpaper | "Omarchy": the pixel "OMARCHY" logo in blue on dark, built in |
| File | `/usr/share/omarchy/themes/tokyo-night/backgrounds/omarchy.webp` |
| Identity | 716 bytes, SHA-256 `ef9c6d4c7763a1d56e97e4e5300ffd45d10995e35273e8b16d3a1e4b36a45566` |
| Package | `omarchy-themes-backgrounds` (2026.12.21-1 when checked), required by `omarchy` |

The file is byte-identical to the one formerly in the Omarchy repository (`themes/tokyo-night/backgrounds/omarchy.webp` before commit `b20666c20` moved backgrounds into that package). It comes with every Omarchy install, so nothing is copied into this repository.

Active wallpaper after `omarchy theme set` is the copy under `~/.local/state/omarchy/current/theme/backgrounds/`.

If a later release renames or drops the file, list `"$(omarchy theme dir tokyo-night)/backgrounds/"`, show the user the options and let them choose; do not substitute one silently. These are user settings: no sudo, and they take effect at once.
