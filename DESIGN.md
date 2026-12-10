---
name: CineMilano
description: Milan cinema showtimes in a stock Material 3 shell, with a Neon marquee theme for after dark.
colors:
  neon-pink: "#FF6EC7"
  neon-cyan: "#00FFFF"
  neon-yellow: "#FFFF33"
  neon-void: "#050505"
  neon-card: "#121212"
  neon-text: "#E0E0E0"
  material-blue: "#2196F3"
  special-event-orange: "#FFA500"
  favorite-red: "#F44336"
  chip-blue-grey: "#607D8B"
  poster-placeholder: "#E0E0E0"
  scrim-black: "#000000"
typography:
  title:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "20px"
    fontWeight: 700
  card-title:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "18px"
    fontWeight: 700
  poster-title:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "14px"
    fontWeight: 700
  showtime-label:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "14px"
    fontWeight: 600
  meta:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "12px"
    fontWeight: 400
  badge:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "10px"
    fontWeight: 700
  neon-appbar:
    fontFamily: "Courier, monospace"
    fontSize: "24px"
    fontWeight: 700
    letterSpacing: "1.5px"
rounded:
  badge: "4px"
  card: "8px"
  neon-surface: "12px"
  showtime-chip: "16px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "16px"
components:
  poster-card:
    backgroundColor: "{colors.neon-card}"
    rounded: "{rounded.card}"
    padding: "8px"
  event-badge:
    backgroundColor: "{colors.special-event-orange}"
    textColor: "#FFFFFF"
    typography: "{typography.badge}"
    rounded: "{rounded.badge}"
    padding: "2px 6px"
  cinema-tag:
    backgroundColor: "{colors.chip-blue-grey}"
    textColor: "#FFFFFF"
    typography: "{typography.meta}"
    rounded: "{rounded.badge}"
  button-neon:
    backgroundColor: "transparent"
    textColor: "{colors.neon-pink}"
    rounded: "{rounded.neon-surface}"
  button-neon-outlined:
    backgroundColor: "transparent"
    textColor: "{colors.neon-cyan}"
    rounded: "{rounded.neon-surface}"
---

# Design System: CineMilano

## Overview

**Creative North Star: "The Late Show Marquee"**

CineMilano is a stock Material 3 app by day and a lit marquee by night. Light is deliberately plain: Flutter's default M3 scheme from a blue swatch (`#2196F3`). Dark is an auditorium after the lights go down: a neutral charcoal surface ladder (`#000000` base up to `#303030`, cards outlined with `#3A3A3A`), projector-silver primary (`#E6E3DC`) and ticket-gold secondary (`#F2C46D`), defined in `AppThemes.dark()`. They get out of the way of posters and times. The Neon theme is the one place the app has a voice: a near-black void (`#050505`) lit by hot pink, electric yellow and cyan, with a Courier app bar.

The system is compact and schedule-first. Content is a two-column poster grid and rows of time chips; the interface is made of small type (10–20px), tight 8/16px spacing and thin chrome. Neon's expressiveness lives entirely in theme overrides (borders, glow, tracking), not in bespoke widgets, so every screen stays legible under all four theme modes.

The two worlds are not yet unified: several widgets hard-code colors (orange event badge, red favorite heart, blue-grey cinema tag) that ignore the active theme, and Neon's yellow/pink/cyan assignments exist only where the theme data reaches.

**Key Characteristics:**
- Stock Material 3 in Light/Dark; expressive only in Neon.
- Dense, scannable: 2-column posters (aspect 0.7), horizontal chip rows, list cards.
- Theme-driven color wherever possible; a few literal status colors.
- Courier monospace only in Neon's app bar title.

## Colors

A neutral Material shell with a three-neon accent set reserved for the Neon theme.

### Primary
- **Neon Pink** (#FF6EC7): Neon theme primary: app bar title and foreground, elevated button text and 2px border, headlines.
- **Material Blue** (#2196F3): Light primary via the blue swatch; also the literal link-blue on the cinema screen action.

### Secondary
- **Electric Yellow** (#FFFF33): Neon secondary: icons (26px), medium headlines.

### Tertiary
- **Bright Cyan** (#00FFFF): Neon tertiary: dividers (1.5px), card borders (1px), card glow at 40% opacity, outlined button text and border.

### Neutral
- **Neon Void** (#050505): Neon scaffold, surface and app bar background.
- **Neon Card** (#121212): Neon card fill, a half-step lighter than the void.
- **Neon Text** (#E0E0E0): Neon body text, off-white for readability.
- **Poster Placeholder** (#E0E0E0): grey placeholder behind and when a poster fails to load.
- **Scrim Black** (#000000 at 50%): backing for the favorite heart button over a poster.

### Status (literal, theme-independent)
- **Special Event Orange** (#FFA500): "special event" badge on poster cards.
- **Favorite Red** (#F44336): filled favorite heart.
- **Version Tag Blue-Grey** (#607D8B): screening-version label on showtime cards.

### Named Rules
**The Three-Neon Rule.** Pink leads, cyan frames, yellow marks. Pink is for text and primary action, cyan for borders, dividers and glow, yellow for icons. Don't swap roles.
**The Theme-Reach Rule.** Prefer `colorScheme` roles over literals so Light, Dark and Neon all stay coherent; literal colors are confined to status marks (event, favorite, cinema tag).

## Typography

**Display/Body Font:** Roboto (Material default, system fallback)
**Neon Title Font:** Courier (monospace), Neon app bar only

**Character:** Plain platform sans for fast reading, with a retro monospace flicker in Neon's title. No custom font is bundled.

### Hierarchy
- **Title** (700, 20px): section headings in settings and the movie detail header.
- **Card Title** (700, 18px): cinema name on showtime cards.
- **Poster Title** (700, 14px): movie title under a poster; paired with meta at 12px grey.
- **Showtime Label** (600, 14px): date header above a row of time chips.
- **Meta** (400, 12px, grey[600]): runtime, secondary details.
- **Badge** (700, 10px, white): special-event label.
- **Neon App Bar** (Courier 700, 24px, +1.5px tracking): Neon title only.

### Named Rules
**The Small-and-Bold Rule.** Hierarchy comes from weight (600/700) at small sizes, not from large display type. Don't introduce a display size.

## Layout

Single-column phone layouts with a sliver app bar that collapses to reveal search, a horizontal chip row and a two-tab bar (Current / Coming Soon). Posters sit in a 2-column grid with 8px outer padding and 0.7 child aspect ratio (shared by the main and favorites screens). Detail screens use 16px page padding and full-width cards with showtime chips in a wrapping row. Chip rows scroll horizontally with 6px gaps and 8px side padding. Spacing is a loose 4/8/16 rhythm. No tablet or landscape-specific layout exists.

## Elevation & Depth

Hybrid. Light/Dark use Material card elevation (2) for poster cards and default M3 surfaces elsewhere. Neon replaces shadow with light: card elevation 4 with a cyan shadow at 40% opacity plus a 1px cyan border, and elevated buttons glow pink (elevation 5) with a 2px pink border.

### Named Rules
**The Glow-Not-Shadow Rule.** In Neon, depth is colored light and outline, never a gray shadow.

## Shapes

Gently rounded and consistent: 8px for poster cards and the search field, 12px for Neon cards and buttons, 4px for badges and cinema tags, 16px for the showtime chip's ink well. Poster images are clipped to the card radius. Borders appear only in Neon (cyan 1px cards, pink/cyan 2px buttons).

## Components

### Poster Card
Poster image fills the upper area on a grey placeholder; title (14px bold) and meta (12px) sit below with 8px padding. A top-right orange badge flags special events; a top-left circular 50%-black scrim holds the favorite heart (white outline, red when saved). Radius 8px, elevation 2 (Neon: 12px, cyan border and glow).

### Chips
- **Filter chip** ("From 21:30", moon icon, no checkmark) and **choice chips** ("All", date chips) in one horizontal row, 40px tall, 6px gap. Selected state uses the M3 selected container.
- **Showtime chip**: M3 `Chip` with a calendar icon and the time, wrapped in an ink well (16px radius). Tap opens the booking URL; long-press adds to the calendar.

### Version Tag
Small blue-grey (#607D8B) rounded-4 label (`CinemaBadge`, white 12px bold) showing the screening version on each showtime card, beside the cinema name. Colors come from the `CinemaColors` theme extension in `lib/theme/app_theme.dart`.

### Buttons
- **Elevated (Neon):** transparent fill, pink text, 2px pink border, 12px radius, bold with 1px tracking, pink glow.
- **Outlined (Neon):** cyan text and 2px cyan border, 12px radius.
- **Light/Dark:** stock M3 buttons.

### Navigation
Sliver app bar with a two-tab `TabBar` (Current / Coming Soon). Favorites and settings are separate pushed screens. Neon tints the app bar title pink (Courier) and icons yellow.

### Inputs / Fields
Search field with 8px outline radius and compact content padding; stock M3 focus behavior.

## Do's and Don'ts

### Do:
- **Do** express brand through theme data (`colorScheme`, card/button/divider themes), so every screen inherits it.
- **Do** keep Neon roles fixed: pink text and action, cyan borders and glow, yellow icons.
- **Do** keep posters and times the visual heroes; chrome stays thin.
- **Do** use 8px card radius in Light/Dark and 12px in Neon.

### Don't:
- **Don't** hard-code new literal colors in widgets; the existing orange/red/blue-grey are the only exceptions.
- **Don't** use gray shadows in Neon; use cyan glow or an outline.
- **Don't** add large display type or bespoke fonts outside Neon's Courier title.
- **Don't** put Neon-only styling (glow, 2px borders) on Light or Dark.
