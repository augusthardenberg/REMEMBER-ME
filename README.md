# RememberMe

A mobile-first web app that nudges you to reconnect with the people you care about.

Every day a **roulette** picks one of your contacts and gives you a small challenge: send a message, record a voice note, give them a call, grab a coffee. When you complete a challenge it becomes a **Memory**, and finishing challenges on consecutive days builds a **streak**. Favourite contacts are 3× more likely to be picked.

Built during the [Le Wagon](https://www.lewagon.com) coding bootcamp, starting from [lewagon/rails-templates](https://github.com/lewagon/rails-templates).

## Features

- **Daily challenge roulette.** One challenge a day, weighted towards favourites.
- **Memories.** A timeline of completed challenges.
- **Contacts.** Add contacts by hand, or import them from WhatsApp (see the [demo limitation](#whatsapp-demo-setup) below).
- **Friends on the app.** A contact whose phone number belongs to a RememberMe user is linked to that account. You can send friend requests and chat inside the app.
- **Badges and streaks.** Badges are awarded with [merit](https://github.com/merit-gem/merit).
- **Installable PWA** with a web push reminder every day at 10:00 (Lisbon time).

## Tech stack

- Ruby 3.3.5, Rails 8.1, PostgreSQL
- Hotwire (Turbo and Stimulus through importmap, so there is no Node build step)
- Bootstrap 5, Sass, Font Awesome
- Devise for accounts, Pundit for authorization
- Active Storage on Cloudinary for profile photos
- Solid Queue, Solid Cache and Solid Cable, all in the main database
- [Whapi](https://whapi.cloud) for WhatsApp

## Getting started

```bash
bin/setup   # install gems, prepare the database, start the server
bin/dev     # start the server later on
```

Then open http://localhost:3000.

Put your environment variables in a `.env` file at the project root. It is loaded by dotenv in development and test.

| Variable | Needed for |
| --- | --- |
| `CLOUDINARY_URL` | Profile photo uploads |
| `WHAPI_TOKEN` | Every WhatsApp API call. Without it, WhatsApp features quietly do nothing. |
| `APP_WHATSAPP_NUMBER` | The phone number connected to Whapi, e.g. `+351 912 345 678`. See below. |
| `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY`, `VAPID_SUBJECT` | Web push notifications |
| `CANONICAL_HOST` | Production only, optional. The custom domain (`www.remember-me.online`); other hosts redirect there. Unset it if the domain lapses (see below). |

## WhatsApp demo setup

Whapi connects **one** WhatsApp number to the app, and the app sends and receives everything through that number. For the demo, this number belongs to one person on the team.

What that means in the app:

- **"Add from WhatsApp" on the Contacts page is only shown to the user whose phone number matches `APP_WHATSAPP_NUMBER`.** The list comes from the connected phone's address book, so other users would otherwise see someone else's contacts. For everyone else the link is hidden, and opening `/contacts/whatsapp` directly redirects them back. They can still add contacts manually.
- Replies that arrive on the connected number are sent by Whapi to `POST /whatsapp/webhook/messages` and are saved on the owner's latest challenge with that contact.
- Numbers are compared on digits only, so `+351 912 345 678` and `351912345678` match.

To set it up:

1. Connect the demo phone in the Whapi dashboard and copy the API token into `WHAPI_TOKEN`.
2. Set `APP_WHATSAPP_NUMBER` to that phone's number.
3. Sign up (or update your profile) with the same phone number.
4. To receive replies, point Whapi's webhook at the app: `heroku run bin/rails whatsapp:webhook` (uses `CANONICAL_HOST`, else the herokuapp.com address).

## Development

```bash
bin/rails test              # run the test suite
bin/rails db:test:prepare   # after adding migrations, before running tests
bin/rubocop                 # lint
bin/ci                      # full local CI: rubocop, security audits, tests, seeds
```

The team works on feature branches and merges them into `master` through GitHub pull requests.

## Changing or dropping the custom domain

The app always works on its herokuapp.com address. The custom domain is only switched on by `CANONICAL_HOST`.
If the domain lapses (or you move to another one), do both, straight away:

```bash
heroku config:unset CANONICAL_HOST -a remember-me     # or config:set CANONICAL_HOST=new.domain
heroku run bin/rails whatsapp:webhook -a remember-me  # WhatsApp replies go to the app's current address
```

Don't wait: whoever buys a lapsed domain would receive the redirected users and the WhatsApp webhook.
