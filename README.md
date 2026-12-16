# Game Box Archive

A Rails 8 app for cataloguing big box PC games: a public archive of titles, each collector's own collection, and a 3D viewer built from scans of every side of the box.

## Stack

- Ruby (see `.ruby-version`), Rails 8.1, PostgreSQL 16
- Hotwire, Propshaft, importmap, ViewComponent
- Solid Queue, Solid Cache and Solid Cable
- RSpec, FactoryBot, Capybara and shoulda-matchers
- Kamal for deploys

## Getting started

```sh
bin/setup          # installs gems, prepares the database and loads seeds
bin/dev            # starts the app on http://localhost:3000
```

The seeds create the demo collector (username `michael` by default, a superadmin) and a few sample titles. Set `DEMO_EMAIL` and `DEMO_PASSWORD` before seeding to choose the demo account's sign-in. `DEMO_COLLECTOR` changes which collection the home page features.

## Accounts

Accounts use [Devise](https://github.com/heartcombo/devise): sign up at `/users/sign_up`, sign in at `/users/sign_in`, and change your email, username or password (or delete your account and collection) under **Account** in the header. Ten wrong passwords in a row lock an account for an hour. Password reset links go out by email, so they need Action Mailer set up to send mail.

Each collector's copies and notes belong to them: the controllers only ever load them through `current_user.collection_items`, so nobody else, superadmins included, can change them. `spec/requests/tenant_isolation_spec.rb` tries every route that changes data as the wrong person.

## Admin access

The admin area is at `/admin`, and an **Admin** link appears in the header once you're signed in as a superadmin, the role for whoever runs the site. From there you can add, edit and delete titles and their box photos, and manage users.

Accounts made through sign-up are collectors. Each collector manages their own copies (condition, notes, acquired date) from a title's page, and only they can change them. To make an account a superadmin, run:

```sh
bin/rails "users:grant_superadmin[michael]"         # by username
bin/rails "users:grant_superadmin[you@example.com]" # or by email address
bin/rails "users:revoke_superadmin[michael]"        # to take it away again
```

After that, superadmins can promote other users from **Admin → Users**.

## Box scans

Each title has six box faces (front, back, top, bottom, left and right). Upload JPEG, PNG, WebP or TIFF files up to 500 MB each, so 600 DPI, 48-bit flatbed scans go straight in.

The file you upload is kept untouched as the archival master and is never served to visitors. The site shows copies made from it, each converted from the scan's colour profile to 8-bit sRGB:

| Variant   | Size (long edge) | Format | Used for |
|-----------|------------------|--------|----------|
| `thumb`   | 320px            | WebP   | Cards, admin previews |
| `display` | 1600px           | WebP   | First load of the 3D viewer |
| `detail`  | 4096px           | JPEG (quality 90, progressive) | 3D viewer once you zoom in or go full screen, and the full-size view |

4096px is the largest texture every WebGL GPU, phones included, is guaranteed to accept, and still gives about 350 DPI across a big box front.

Image processing uses libvips. On macOS, `brew install vips` brings in TIFF and colour profile (Little CMS) support; check with `vips -l | grep -E "tiffload|icc_transform"`.

## Game metadata lookup

On **Admin → Titles → New title**, typing in the Name field searches game databases. Pick a game from the list and the form fills in its publisher, developer, release year, genre, platform and description, ready for you to check before saving.

- **Wikidata** works out of the box with no account or keys.
- **IGDB** has fuller details for old PC games (every publisher and developer it credits, cleaner genres, longer summaries) and box cover thumbnails, which show beside the name search and the Find on PriceCharting results. It's searched first once its keys are set, and it's free:
  1. Sign in at [dev.twitch.tv/console](https://dev.twitch.tv/console) (turn on two-factor authentication if it asks).
  2. Register an application: any name, OAuth redirect URL `http://localhost`, category **Application Integration**, client type **Confidential**.
  3. Open the app, copy the **Client ID**, and press **New Secret** to get a client secret.
  4. Run `bin/rails credentials:edit` and add:

     ```yaml
     igdb:
       client_id: your-client-id
       client_secret: your-client-secret
     ```

     or set `IGDB_CLIENT_ID` and `IGDB_CLIENT_SECRET` in the environment instead. Restart `bin/dev` afterwards.

If a source is slow or unreachable the app falls back to the next one, and if none answer you can still type the details in by hand. Wikimedia asks API clients to identify themselves, so you can set `GAME_METADATA_USER_AGENT` to something like `BigBoxArchive/1.0 (you@example.com)`.

### Refreshing existing titles

Each title has a **Refresh metadata** button (on its edit page, and as **Refresh** in the titles list). It finds the game by the title's IGDB link or Wikidata item, or else by searching for its name and year, and asks you to pick when that isn't certain. It then shows each field that would change, with the current and new values side by side; untick any you want to keep and press **Update ticked fields**. The name and your copy's own details (edition, media, box contents, system requirements, dimensions, photos) are never touched.

To fill in only the blank fields on every title at once:

```sh
bin/rails titles:refresh_metadata
```

It never overwrites anything, and lists the titles it couldn't match for certain so you can refresh those by hand.

## Market value

Each title page has a **Market value** section listing what the game sells for in each condition (sealed, complete in box, loose, box only), one row per source, with when it was last checked.

- **Archive estimate**: values you type on the admin title form under **Market value**, each with an optional link to where it came from.
- **PriceCharting** guide values and the median of recent **Mercari** sales, both read through [Scrappa](https://scrappa.co). They need its API key; run `bin/rails credentials:edit` and add:

  ```yaml
  scrappa:
    key: your-scrappa-key
  ```

  or set `SCRAPPA_API_KEY`. Then press **Refresh prices** on a title's edit page, or refresh every title at once (each title spends about two Scrappa credits, and answers are cached for a day):

  ```sh
  bin/rails titles:refresh_prices
  ```

  **eBay listings** come from eBay's own Browse API. It only shows live listings, so these are asking prices (median of the Buy It Now listings of the game in Video Games), not sold prices. It needs a free eBay developer **Production** keyset from [developer.ebay.com](https://developer.ebay.com) (choose the marketplace account deletion exemption, since the archive stores no eBay user data):

  ```yaml
  ebay:
    client_id: your-app-id
    client_secret: your-cert-id
  ```

  or set `EBAY_CLIENT_ID` and `EBAY_CLIENT_SECRET`. A source without its keys is skipped.

  The first refresh links each title to the PriceCharting PC game closest to its name, ignoring punctuation, a leading "The" and edition brackets, and preferring the edition on the box, then a "[Big Box]" listing. When nothing is close enough, **Refresh prices** opens **Find on PriceCharting**, which lists the nearest games to pick from or takes a pasted pricecharting.com link. The dashboard's **Link games on PriceCharting** to-do lists every title still unlinked. Mercari has no "complete in box" field, so its sales are sorted by the words in each listing's title (sealed, box only, disks only, and so on); a game with no recent sales there just shows no Mercari row.

## Project tasks

Planned work lives in [`backlog/`](backlog/) as plain Markdown files, one per task, tracked with [Backlog.md](https://github.com/MrLesk/Backlog.md) (free and open source). Tasks are committed with the code, so they show up in diffs and pull requests and can be edited in any text editor.

Install the command line tool once (it needs Node.js, `brew install node` if you don't have it):

```sh
npm install -g backlog.md   # or: brew install backlog-md
```

Then, from the project folder:

```sh
backlog board                     # Kanban board in the terminal
backlog browser                   # the same board in a web page at http://localhost:6420
backlog task list --plain         # every task as text
backlog task 1                    # show one task
backlog task create "Add a wishlist" -l feature --priority medium
backlog task edit 1 -s "In Progress" -a @tmichaelf
backlog task edit 1 --check-ac 1  # tick an acceptance criterion
backlog task edit 1 -s Done
```

Statuses are **To Do**, **In Progress** and **Done**. `backlog cleanup` archives old done tasks off the board. Commit the changed files under `backlog/` along with the work they describe.

## Tests

```sh
bundle exec rspec  # the specs
bin/ci             # lint, security scans and specs, as CI runs them
```
