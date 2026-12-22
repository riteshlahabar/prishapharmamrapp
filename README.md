# Prisha Pharma — Medical Representative App

Flutter field-sales app for Medical Representatives: geo-stamped check-in/out, client visits with photo capture, and offline-tolerant client lists.

**Stack:** Flutter · Dart · Riverpod 3 · go_router · Dio · Drift (SQLite) · Geolocator · image_picker

## Overview

The field app for Medical Representatives working the Prisha Pharma client base. Reps mark presence at the start and end of the day, visit doctors, hospitals and medical stores, and record what was discussed and ordered. Presence and visits are both stamped with GPS coordinates; visits also carry a photo.

## Features

- Check-in and check-out presence marking, each geo-stamped
- Visit entry against any assigned client, with GPS coordinates and a captured photo
- Per-visit product lines drawn from the shared catalogue
- Add and edit clients directly from the field
- Client list available offline and reconciled through a server sync-state endpoint

## Technical highlights

- Riverpod 3 for state, go_router for navigation and Dio for the API layer
- Drift (SQLite) local database so the client list and queued work survive a dropped connection
- Geolocator for coordinate capture on both presence and visit records
- Authenticates against the Laravel backend with Sanctum bearer tokens

## Related repositories

- [`prishapharmacrm`](https://github.com/riteshlahabar/prishapharmacrm) — Laravel 13 backend, admin panel and REST API
- [`prishapharmatellecallerapp`](https://github.com/riteshlahabar/prishapharmatellecallerapp) — Companion Flutter app for Telecallers

---

Built with **Claude Code (Claude Max)** as the primary development workflow — agent-driven feature delivery, specification and documentation-first development, AI code review and automated test generation.

**Ritesh Lahabar** — Flutter & Laravel developer, Amravati, India  
[GitHub](https://github.com/riteshlahabar) · [LinkedIn](https://www.linkedin.com/in/ritesh-lahabar-0a674b170)
