# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Milan cinephiles deciding what to watch, where, and when. They care about the full spread of Milan cinemas (including independent ones), not just multiplex listings. The job: find a film, compare showtimes across cinemas and dates, and commit (book or add to calendar).

## Product Purpose

CineMilano (Flutter app, repo `Cinema-Milano`) shows what is playing and coming soon in Milan cinemas, with per-cinema, per-date showtimes and booking links. Success is a cinephile reaching a chosen showtime in a few taps and not missing a screening of a film they care about.

## Positioning

A custom scraper backend (`home.alecostantini.dev`) aggregates showtimes from Milan cinema sites into one place, so coverage is not limited to what big aggregators list. Combined with favorites that trigger background alerts for new showtimes, it is a watchlist-driven tool, not just a listing.

## Operating Context

- Data comes from a self-hosted REST API (`/movies`, `/movies/current`, `/movies/comingsoon`, `/movies/details`).
- Distributed as an APK via GitHub Releases with an in-app updater; not on a store.
- Background task (Workmanager, every 2h) diffs favorites' showtimes and sends local notifications.
- Italian-language cinema context; showtimes are local Milan times.

## Capabilities and Constraints

- Current / Coming Soon tabs, movie detail with showtimes per cinema and date.
- "Questa sera all'Anteo" section on Now Showing (tonight's shows from 21:30 at Anteo Palazzo del Cinema); long-press a showtime to add it to the device calendar; "View on Letterboxd" link.
- Favorites (local, SharedPreferences) with new-showtime notifications.
- Themes: System, Light, Dark, Neon.
- Targets Android and iOS; design language should adapt per OS. iOS distribution/update path is undecided (the in-app updater is Android-only).

## Brand Commitments

Name: CineMilano. The Neon theme (pink/cyan/yellow) is an existing option; whether it is a binding identity was not confirmed.

## Evidence on Hand

Real scraped data via the backend; `movies.json` sample in repo root. No testimonials, user counts or store ratings exist; do not fabricate.

## Product Principles

1. Showtimes first: the path from film to a bookable time is the product.
2. Cinephile breadth over mainstream polish: all Milan cinemas, including independents, count.
3. Watchlist over browsing: favorites and alerts reward repeat use.
4. Respect each OS's native expectations.

## Accessibility & Inclusion

No product-specific requirement established; follow platform defaults.
