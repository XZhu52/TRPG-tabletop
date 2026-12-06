# Mythos Table

Live site: https://mythos-table.onrender.com

**Demo login:** `alice@example.com` / `password` (the Keeper of the sample campaign).
To see the player's side, sign in as `dave@example.com` / `password` in a second browser.
The free server sleeps when idle, so the first page can take about a minute to load.

An online tabletop for Call of Cthulhu–style investigations. The Keeper builds scenes on clickable maps and reveals clues to exactly the investigators who find them; players explore the same live map, chat, roll dice, and keep a log of everything they've found.

## Features

- Campaigns with invite codes; Keeper and investigator seats with portraits
- Scenes with uploaded or linked maps; the Keeper clicks the map to place clues
- Per-player clue reveals, a clue panel, and a clue log
- Live updates over Action Cable: reveals, scene changes ("move the table"), tokens, chat
- Server-side dice: `.r 3d6+2`, `.rc Spot Hidden 60` (7th-edition success levels), `.sc 1/1d6 55`
- Draggable investigator tokens
- Optional AI clue assistant with your own OpenAI, Claude, or Gemini key (stored only in your browser)

## Run locally

```bash
bundle install
bin/rails db:prepare
bin/rails sample_data
bin/dev
```

Sample accounts (password `password`): `alice@example.com` (Keeper), `bob@example.com`, `carol@example.com`, `dave@example.com` (players), `erin@example.com` (Keeper of a second campaign).

## Deploying

The app is pre-configured for Render's free tier with an external Neon Postgres
database; the walkthrough is the [Deploying a Rails App to Render](https://learn.firstdraft.com/lessons/215-rails-on-render)
lesson, and the reasons behind each setting are in
[Configuring Rails for Render's Free Tier](https://learn.firstdraft.com/lessons/875-configuring-rails-for-render-free-tier).

1. Create a Neon project and copy its **direct** connection string (no `-pooler` in the hostname).
2. In Render, choose **New → Blueprint**, pick this repository, and paste the connection string when asked for `DATABASE_URL`.
3. The first boot creates the tables and, because `SEED_DEMO_DATA` is `true`, loads the sample campaign. Set it to `false` in Render to start with an empty site.

Uploaded images are stored in the database (`active_storage_db`), because Render's free disk is wiped on every deploy.

Environment variables in production:

| Key | Who sets it | What it does |
|---|---|---|
| `DATABASE_URL` | you, once, when Render creates the Blueprint | Your Neon **direct** connection string (no `-pooler` in the hostname) |
| `SECRET_KEY_BASE` | Render generates it | Signs cookies and sessions; no `config/master.key` is needed |
| `SEED_DEMO_DATA` | `render.yaml` (`true`) | Load the sample campaign on first boot when there are no users |
| `ROLLBAR_ACCESS_TOKEN` | you, optional | Turns on error reporting to [Rollbar](https://rollbar.com); without it Rollbar stays silent |
| `WEB_CONCURRENCY`, `RAILS_MAX_THREADS`, `DB_POOL`, `SOLID_QUEUE_IN_PUMA` | `render.yaml` | The single-process, 512 MB memory profile (see `config/puma.rb`) |
| `SOLID_QUEUE_POLL_INTERVAL`, `SOLID_QUEUE_DISPATCH_INTERVAL`, `SOLID_CABLE_POLL_INTERVAL` | optional | Seconds between database polls in production (default 5, 5, 1); lower them only if you can afford the bandwidth |
| `SOLID_CACHE_MAX_SIZE_MB` | optional | Cache budget inside the shared database (default 64) |
| `RACK_ATTACK_LIMIT` | optional | Requests allowed per IP per five minutes (default 300) |

No AI key is configured on the server: each user pastes their own in **AI settings**.

All files are covered by the MIT license, see [LICENSE.txt](LICENSE.txt).
