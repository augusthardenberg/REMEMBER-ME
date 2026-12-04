# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this app is

RememberMe is a mobile-first Rails 8.1 app (Le Wagon bootcamp project, generated from `lewagon/rails-templates`) that nudges users to reconnect with people. Each day a "roulette" picks one of the user's contacts and assigns a challenge (message, call, coffee…). Completed challenges become "Memories". Friends' WhatsApp replies come in through a webhook.

## Commands

```bash
bin/setup                 # install gems, prepare DB, start server
bin/dev                   # run the server (just `rails server`, no JS/CSS watchers)
bin/rails db:migrate
bin/rails db:test:prepare # needed after new migrations, before running tests

bin/rails test                                           # all tests
bin/rails test test/controllers/whatsapp_webhooks_controller_test.rb      # one file
bin/rails test test/controllers/whatsapp_webhooks_controller_test.rb:17   # one test (by line)

bin/rubocop               # lint (config in .rubocop.yml; test/, db/, config/ are excluded; max line 120)
bin/rails zeitwerk:check  # catches misnamed files (e.g. a controller file whose name doesn't match its class)
bin/ci                    # full local CI: setup, rubocop, bundler-audit, importmap audit, brakeman, tests, seeds
```

PostgreSQL databases: `remember_me_development` / `remember_me_test`. Solid Cache/Queue/Cable tables live in the main database (no separate DBs).

## Architecture

**Domain model** (`app/models`):
- `User` (Devise, plus a `name` column and a Cloudinary `photo` via Active Storage) `has_many :contacts` (foreign key `asker_id`) and `has_many :challenges, through: :contacts`.
- `Contact` belongs to `asker` (the owning User) and optionally `receiver` (a User if the friend is also on the app). `favourite` contacts get `Contact::FAVOURITE_WEIGHT` (3×) in the roulette via `roulette_weight`. Use this constant and method rather than hard-coding 3, because the profile/contacts pages display odds computed from it. `Contact.with_phone(number)` matches phone numbers by digits/suffix (used by the WhatsApp webhook).
- `Challenge` belongs to a contact. `status` is a string enum: `created` / `started` / `completed`; other values raise. `category` is free text describing the way of contact; `Challenge#category_icon` maps it to a Font Awesome class by regex, and `status_label` gives the display text.
- `Message` is an incoming WhatsApp reply (belongs to `user` and `challenge`).

**Authorization:** `ApplicationController` requires Devise login and Pundit for every action. `verify_authorized` runs after non-index actions, and `verify_policy_scoped` after `index`. Every new action must call `authorize` / `policy_scope` or explicitly skip those callbacks. Policies live in `app/policies`. `skip_pundit?` exempts Devise and `pages` controllers. Controllers without an `index` action that skip callbacks need `raise: false`, because the `only: :index` callback otherwise errors.

**Routes worth knowing:** Memories is `GET /memories` → `challenges#index`; there is no `/challenges` index. Profile is a singular `resource :profile` (show/edit/update); the account form updates name freely but requires `current_password` for email/password changes (`update_with_password`). `PATCH /contacts/:id/favourite` toggles a favourite and `redirect_back`s. `POST /whatsapp/webhook/messages` receives Whapi webhooks.

**WhatsApp integration:** `app/services/whatsapp.rb` is a thin HTTP client for the Whapi API (`WHAPI_TOKEN` env var). `WhatsappWebhooksController` is unauthenticated (skips CSRF, Devise and Pundit) and receives Whapi's `messages[]` payload.

**Front end:** server-rendered ERB + Hotwire (Turbo, Stimulus via importmap; no Node build). Sprockets + `sassc-rails` with Bootstrap 5 and font-awesome-sass. The `contacts#index` page uses Turbo morph refresh (`turbo_refreshes_with method: :morph, scroll: :preserve`) so favourite toggles update counters without a reload.

**Layout and styling conventions:**
- `layouts/application.html.erb` wraps every page in `.rm-app`. For signed-in users it renders `shared/_header` (logo + streak, plus an optional left button supplied via `content_for :header_action`, typically a `.rm-back` arrow) and the bottom nav `shared/_navbar`. Views should not render their own `.rm-app` wrapper or header.
- The design system is the `rm-` BEM classes. Tokens (`--rm-bg`, `--rm-accent`, `--rm-radius`, …) and base components (`.rm-card`, `.rm-btn`, `.rm-stat(s)`, `.rm-greeting`, `.rm-section-title`) are defined in `stylesheets/pages/_home.scss`. Avatars, forms (`.rm-form`, `.rm-field`, `.rm-input`), menu rows (`.rm-menu__item`) and the contact list are in `_profile.scss`; timeline/status pills are in `_memories.scss`. Reuse these before adding new styles, and register new page partials in `stylesheets/pages/_index.scss`. Fonts: Nunito (`$headers-font`), Work Sans (`$body-font`), plus Special Elite (`$typewriter-font`) and Caveat (`$hand-font`) as accents. Nostalgic "photo album" layer (flat soft-circle wallpaper on `body` that scrolls with the page, polaroids, washi tape, handwritten titles, typewriter dates, stamp pills) lives in `pages/_nostalgia.scss`, imported last; it keeps the original colours.
- The bottom-nav icons are Font Awesome icons (outlined, solid on the active tab).
- `ApplicationHelper#display_name` and `#initials` are used for users and contacts without photos.

**Environment variables** (`.env` via dotenv in dev/test): `CLOUDINARY_URL` (Active Storage service in development and production), `WHAPI_TOKEN`.

## Workflow

The team works on feature branches merged to `master` through GitHub PRs.
