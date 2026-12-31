# Yaksha Linux Design System

**Design language: Obsidian Forge.** This document is the source of truth for every Yaksha surface: boot menu, login screen, desktop, terminal and web.

Three rules decide most questions:

1. **Obsidian first.** Dark surfaces cover almost everything. Color is an event, not a background.
2. **Crimson acts, gold marks.** Crimson is for focus, selection and primary actions. Gold is for identity, highlights and values.
3. **Cut, don't round.** Corners are square or cut at an angle. Shapes are symmetrical around a vertical axis.

## Contents

- [Logo](#logo)
- [Color tokens](#color-tokens)
- [Terminal palette](#terminal-palette)
- [fastfetch logo](#fastfetch-logo)
- [Typography](#typography)
- [Desktop and window managers](#desktop-and-window-managers)
- [LightDM](#lightdm)
- [GRUB and Plymouth](#grub-and-plymouth)

---

## Logo

| File | Name | Use |
|---|---|---|
| [`yaksha-logo-v1-mask.svg`](./logos/yaksha-logo-v1-mask.svg) | Mask | Primary mark: README, wallpaper, installer, about screens |
| [`yaksha-logo-v2-monogram.svg`](./logos/yaksha-logo-v2-monogram.svg) | Monogram | Compact mark: menu button, favicon, watermarks |
| [`yaksha-logo-v3-crest.svg`](./logos/yaksha-logo-v3-crest.svg) | Crest | Contained mark: avatars, stickers, badges |
| [`yaksha-logo-mono-white.svg`](./logos/yaksha-logo-mono-white.svg) | Mono white | One-color contexts: GRUB, Plymouth, print on dark |

All logos share a `512 × 512` viewBox and mirror exactly around `x = 256`.

- **Clear space:** at least 1/8 of the logo width on every side.
- **Minimum size:** 16 px for the mask, monogram and mono white; 24 px for the crest.
- **Backgrounds:** the three color logos work on dark and light. Mono white is for dark backgrounds only.
- **Do not** recolor, rotate, stretch, outline or add drop shadows. A soft crimson glow behind the mask is allowed on obsidian.

---

## Color tokens

### Surfaces and borders

| Token | Hex | Use |
|---|---|---|
| `surface-0` | `#09090D` | Desktop, terminal and page background |
| `surface-1` | `#111118` | Panels, windows, menus |
| `surface-2` | `#1A1A24` | Raised items, inputs, hover |
| `border-subtle` | `#2A2A38` | Dividers, unfocused windows |
| `border-strong` | `#3A3A4D` | Input outlines, scrollbars |
| `border-focus` | `#E11D48` | Focused window or field |

### Accents

| Token | Hex | Use |
|---|---|---|
| `crimson` | `#E11D48` | Fills, borders, buttons, large headings |
| `crimson-bright` | `#FF2A54` | Crimson text and icons, hover state |
| `crimson-deep` | `#8E1230` | Shaded facets, pressed state; never text |
| `gold` | `#D4AF37` | Secondary borders, icons |
| `gold-bright` | `#F5C451` | Gold text, highlighted values |

### Text

| Token | Hex | Use |
|---|---|---|
| `text-primary` | `#F1F5F9` | Headings and body |
| `text-secondary` | `#CBD5E1` | Supporting copy |
| `text-muted` | `#94A3B8` | Captions, metadata, inactive labels |
| `text-disabled` | `#64748B` | Disabled controls only |

### Status

| Token | Hex | Meaning |
|---|---|---|
| `success` | `#3FB27F` | Completed, connected, healthy |
| `warning` | `#F5C451` | Needs attention |
| `error` | `#FF2A54` | Failed, destructive |
| `info` | `#82AAFF` | Neutral information |

Error and warning share hues with the brand accents, so status must never rely on color alone. Always pair it with an icon or a word.

### Contrast

WCAG 2.x contrast ratios. Normal text needs 4.5:1; large text and interface parts need 3:1.

| Foreground | on `#09090D` | on `#111118` | on `#1A1A24` | Small text |
|---|---:|---:|---:|---|
| `#F1F5F9` | 18.14 | 17.16 | 15.75 | Yes |
| `#CBD5E1` | 13.39 | 12.66 | 11.62 | Yes |
| `#94A3B8` | 7.75 | 7.33 | 6.73 | Yes |
| `#F5C451` | 12.21 | 11.54 | 10.60 | Yes |
| `#D4AF37` | 9.45 | 8.94 | 8.20 | Yes |
| `#FF2A54` | 5.41 | 5.11 | 4.69 | Yes |
| `#E11D48` | 4.23 | 4.00 | 3.67 | No, large text and shapes only |
| `#64748B` | 4.18 | 3.95 | 3.63 | No, disabled state only |

On a crimson button, use pure `#FFFFFF` for the label (4.70:1). `#F1F5F9` falls just short at 4.29:1.

---

## Terminal palette

| # | Name | Normal | # | Name | Bright |
|---:|---|---|---:|---|---|
| 0 | Black | `#1A1A24` | 8 | Bright black | `#64748B` |
| 1 | Red | `#E11D48` | 9 | Bright red | `#FF2A54` |
| 2 | Green | `#3FB27F` | 10 | Bright green | `#5FD39E` |
| 3 | Yellow | `#D4AF37` | 11 | Bright yellow | `#F5C451` |
| 4 | Blue | `#5B8DEF` | 12 | Bright blue | `#82AAFF` |
| 5 | Magenta | `#B565D9` | 13 | Bright magenta | `#D08CF0` |
| 6 | Cyan | `#3FB5C4` | 14 | Bright cyan | `#6AD7E3` |
| 7 | White | `#CBD5E1` | 15 | Bright white | `#F1F5F9` |

Background `#09090D`, foreground `#F1F5F9`, cursor `#FF2A54`, selection `#8E1230` with `#F1F5F9` text.

### Alacritty

```toml
[window]
opacity = 0.94
padding = { x = 14, y = 12 }

[font]
size = 11.0
normal = { family = "JetBrains Mono", style = "Regular" }
bold = { family = "JetBrains Mono", style = "Bold" }

[colors.primary]
background = "#09090D"
foreground = "#F1F5F9"

[colors.cursor]
text = "#09090D"
cursor = "#FF2A54"

[colors.selection]
text = "#F1F5F9"
background = "#8E1230"

[colors.normal]
black = "#1A1A24"
red = "#E11D48"
green = "#3FB27F"
yellow = "#D4AF37"
blue = "#5B8DEF"
magenta = "#B565D9"
cyan = "#3FB5C4"
white = "#CBD5E1"

[colors.bright]
black = "#64748B"
red = "#FF2A54"
green = "#5FD39E"
yellow = "#F5C451"
blue = "#82AAFF"
magenta = "#D08CF0"
cyan = "#6AD7E3"
white = "#F1F5F9"
```

### Neovim

| Role | Color | Role | Color |
|---|---|---|---|
| `Normal` background | `#09090D` | `Keyword` | `#FF2A54` |
| `CursorLine` | `#111118` | `Function` | `#F5C451` |
| `Visual` | `#8E1230` | `String` | `#5FD39E` |
| `LineNr` | `#64748B` | `Type` | `#6AD7E3` |
| `CursorLineNr` | `#F5C451` | `Number`, `Constant` | `#D08CF0` |
| `Comment` | `#94A3B8` italic | `Identifier` | `#F1F5F9` |

Map `vim.g.terminal_color_0` to `vim.g.terminal_color_15` onto the palette table above.

### Rofi

```css
* {
    bg:        #111118F2;
    bg-raised: #1A1A24;
    border:    #E11D48;
    fg:        #F1F5F9;
    fg-muted:  #94A3B8;
    selected:  #E11D48;
    on-select: #FFFFFF;
    accent:    #F5C451;
}

window  { width: 620px; border: 2px; border-color: @border; border-radius: 0; background-color: @bg; }
prompt  { text-color: @accent; }
entry   { text-color: @fg; placeholder-color: @fg-muted; }
listview { lines: 7; spacing: 4px; }
element { padding: 9px 12px; }
element selected { background-color: @selected; text-color: @on-select; }
```

---

## fastfetch logo

[`ascii/yaksha-ascii.txt`](./ascii/yaksha-ascii.txt) is 36 columns by 19 rows. That leaves room for system information in an 80-column terminal.

The file is a ready-to-use fastfetch logo. fastfetch prints everything in it, so the color notes live here instead.

| Placeholder | Part of the mask | Color | 24-bit ANSI | 16-color fallback |
|---|---|---|---|---|
| `$1` | Horns, face, jaw | Crimson `#FF2A54` | `38;2;255;42;84` | `91` |
| `$2` | Crown jewel, eyes, tusks | Gold `#F5C451` | `38;2;245;196;81` | `93` |

```jsonc
// ~/.config/fastfetch/config.jsonc
{
  "logo": {
    "type": "file",
    "source": "/usr/share/yaksha/yaksha-ascii.txt",
    "color": { "1": "38;2;255;42;84", "2": "38;2;245;196;81" },
    "padding": { "top": 1, "left": 2, "right": 3 }
  },
  "display": {
    "color": { "keys": "38;2;245;196;81", "title": "38;2;255;42;84" }
  }
}
```

---

## Typography

| Role | Typeface | Weight | Size / line height |
|---|---|---:|---|
| Display | Space Grotesk | 700 | 40 / 44 px |
| Heading 1 | Space Grotesk | 700 | 28 / 34 px |
| Heading 2 | Space Grotesk | 600 | 20 / 28 px |
| Interface and body | Inter | 400, 500 | 14 / 22 px |
| Caption | Inter | 500 | 12 / 16 px |
| Terminal and code | JetBrains Mono | 400, 700 | 11 pt / 1.3 |

- Fallbacks: `Space Grotesk, Inter, system-ui, sans-serif` and `JetBrains Mono, ui-monospace, monospace`.
- All three typefaces are published under the SIL Open Font License.
- The wordmark in the banner is custom-drawn vector lettering, not a font. Use the artwork; do not retype it.

---

## Desktop and window managers

| Property | i3wm | XFCE4 |
|---|---|---|
| Inner gap | 10 px | n/a |
| Outer gap | 4 px | n/a |
| Window border | 2 px | 1 px |
| Focused border | `#E11D48` | `#E11D48` |
| Unfocused border | `#2A2A38` | `#2A2A38` |
| Bar height | 30 px, top | 30 px, top |
| Bar background | `#111118` at 95% | `#111118` at 95% |
| Corner radius | 0 | 0 |
| Terminal opacity | 94% | 94% |
| Inactive window opacity | 100% | 100% |
| Icon size in bar | 16 px | 16 px |
| Animation | 120 ms fade at most | 120 ms fade at most |

Opacity needs a compositor: `picom` under i3, the built-in compositor under XFCE4.

### i3

```text
font pango:JetBrains Mono 10
default_border pixel 2
gaps inner 10
gaps outer 4

# class                 border  backgr. text    indicator child_border
client.focused          #E11D48 #E11D48 #FFFFFF #F5C451   #E11D48
client.focused_inactive #3A3A4D #1A1A24 #CBD5E1 #3A3A4D   #3A3A4D
client.unfocused        #2A2A38 #111118 #94A3B8 #2A2A38   #2A2A38
client.urgent           #F5C451 #F5C451 #09090D #F5C451   #F5C451
```

### Bar layout

- **Left:** monogram, then workspaces. The active workspace is a crimson block with a white label.
- **Center:** window title in `text-secondary`.
- **Right:** network, audio, memory, clock. Icons in gold, values in `text-primary`.

### Wallpapers

| File | Default for |
|---|---|
| [`yaksha-obsidian-emblem.svg`](./wallpapers/yaksha-obsidian-emblem.svg) | XFCE4 session, LightDM |
| [`yaksha-dev-minimal.svg`](./wallpapers/yaksha-dev-minimal.svg) | i3wm session |

---

## LightDM

- **Background:** the emblem wallpaper, darkened with `#09090D` at 55%.
- **Login panel:** 380 px wide, centered, opaque `#111118`, 1 px `#2A2A38` border and a 2 px crimson top edge.
- **Mark:** the mask at 88 px above the user name.
- **Fields:** `#1A1A24` fill, `#3A3A4D` border, crimson border on focus, 40 px high.
- **Button:** crimson fill, white label, full panel width.
- **Session selector:** always visible inside the panel, showing `XFCE4` and `i3wm`. The selected session has a gold border and gold text.
- **Error text:** `#FF2A54` with an icon, directly below the password field.

## GRUB and Plymouth

- **Background:** flat `#09090D`. Avoid subtle gradients, which band at low color depth.
- **Mark:** mono white, centered in the upper third, 128 px at 1080p.
- **Menu items:** `#CBD5E1` on obsidian, 40 px rows. The selected row is a crimson block with a white label.
- **Countdown:** gold bar, 2 px high, below the menu.
- **Help line:** `#94A3B8`, bottom center.
- **Plymouth:** mono white mark centered, with a 2 px crimson progress line 240 px wide beneath it.

Neither GRUB nor Plymouth can load SVG files. The build must export PNG copies at 1×, 1.5× and 2×, and convert JetBrains Mono for GRUB with `grub-mkfont`.
