# Archived looks

Desktop designs that Yaksha Linux does not use at the moment. Nothing here goes into the ISO.

| Folder | Look |
|---|---|
| [forged](./forged/forged.webp) | Dimensional icons, floating bar and dock, obsidian moonstone wallpaper |
| [temple](./temple/temple.webp) | Maroon lacquer and gold, medallion icons, serif headings |
| [first-line-icons](./first-line-icons/1-desktop-menu.webp) | The first working theme, with crimson and gold line icons |

**Forged** and **Temple** are drawings, not themes. `source/` has their HTML pages, with every icon as SVG in `lib.js` and the moonstone in `moon.js`. To render them on a Mac with Chrome:

```bash
bash branding/archive/source/shot.sh forged temple
```

**first-line-icons** was a complete theme. `theme-and-configs.tar.gz` holds its icon theme and all desktop configuration, with the same paths as in this repository. `scripts/02-build-rootfs.sh` has changed since then, so it needs changes too before it can build that theme again.
