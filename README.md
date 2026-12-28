# Translation Center

A mountable Rails engine that lets the users of your app translate it
through a web interface. Translators propose translations and vote on them,
admins accept them, and the accepted translations can be served from the
database or exported back to yaml.

Translation Center was written by [BadrIT](https://github.com/BadrIT/translation_center)
(Mahmoud Khaled, Khaled Abdelhady and contributors), who keep the original at
`BadrIT/translation_center`. This repository is a copy of it, ported to
Rails 8 and Ruby 3.2+, with an RSpec suite and the security fixes listed in
[CHANGELOG.rdoc](CHANGELOG.rdoc). The `translation_center` gem on
rubygems.org is BadrIT's 2.0.2 release, not this version.

![View category translations](samples/view_keys.png)

## Stack

- Ruby 3.2 or newer (CI runs 3.2, 3.3 and 3.4)
- Rails 8.0 or 8.1 (CI runs both)
- Sprockets (`sprockets-rails`) for the engine's own pages, which use
  jQuery, jQuery UI and Bootstrap 2
- [Devise](https://github.com/heartcombo/devise), or your own
  `authenticate_user!` and `current_user` (see below)
- [acts_as_votable](https://github.com/ryanto/acts_as_votable) for votes and
  [audited](https://github.com/collectiveidea/audited) for the activity log
- HAML views

## Features

- Translators and admins, taken from your own user model
- Records each key the app looks up, so it can be translated
- Right-to-left and left-to-right languages
- An inspector that marks keys on your app's pages and links to them
- yaml import and export
- Translations served from yaml or from the database
- A dashboard with per-language progress and an activity log

## Installation

```ruby
# Gemfile
gem "devise"
gem "translation_center", github: "IslamElsayed/translation_center"
```

```bash
bundle install
bin/rails generate translation_center:install en ar de
bin/rails db:migrate
```

The install generator copies:

- the migrations for the categories, keys and translations tables, with one
  status column per language you list (English only if you list none)
- a migration for the `votes` table (acts_as_votable)
- the `audited` migration
- `config/translation_center.yml`
- `app/assets/images/translation_center_logo.png`, which you can replace

List the same languages in `config/translation_center.yml`:

```yaml
development:
  lang:
    en:
      name: 'English'
      direction: 'ltr'
    ar:
      name: 'Arabic'
      direction: 'rtl'
    de:
      name: 'German'
      direction: 'ltr'
```

The engine sets `I18n.available_locales` to these languages when the app
boots.

Mark your user model as the translator and mount the engine:

```ruby
class User < ApplicationRecord
  devise :database_authenticatable
  acts_as_translator
end
```

```ruby
# config/routes.rb
mount TranslationCenter::Engine => "/translation_center"
```

Your app needs a `root` route, because the engine's layout links back to
`main_app.root_path`.

Then load your existing yaml translations into the database:

```bash
bin/rails translation_center:synch
```

### Admins

Every translator is an admin until you say otherwise. Admins can accept,
unaccept and delete translations, rename and delete keys, delete categories,
and use the dashboard. Override `can_admin_translations?` on the translator
model:

```ruby
def can_admin_translations?
  admin?
end
```

Requests from translators who are not admins get a 403 on those actions.

### Without Devise

The engine's controllers call `authenticate_user!` as a before action and
use `current_user`. If you don't use Devise, define both on
`TranslationCenter::ApplicationController`, for example from a
`config.to_prepare` block, and expose `current_user` with `helper_method`.

### Translator model and identifier

`translator_type` (default `User`) names the translator model, and
`identifier_type` (default `email`) names the attribute shown for a
translator in the activity log and on translations. Set either in
`config/translation_center.yml` if yours differ.

## Configuration

`config/translation_center.yml` has one section per environment. It is read
with yaml aliases and ERB. Without the file the engine uses its defaults and
prints a warning.

| Key | Default | Meaning |
| --- | --- | --- |
| `enabled` | `false` | Record looked-up keys and apply `i18n_source` and the inspector |
| `lang` | English only | Languages, with display name and direction |
| `i18n_source` | `yaml` | `db` serves accepted translations from the database |
| `inspector` | `missing` | `all`, `missing` or `off` |
| `save_default_translation` | `true` | Store the titleized key name as the English translation of a new key |
| `accept_admin_translations` | `true` | Translations written by admins are accepted directly |
| `yaml_translator_identifier` | `coder@tc.com` | The translator imported yaml translations belong to; created if missing |
| `yaml2db_translations_accepted` | `true` | Imported yaml translations are accepted |
| `identifier_type` | `email` | See above |
| `translator_type` | `User` | See above |

## Usage

With `enabled: true`, a lookup such as `t("posts.index.title")` stores the
key `posts.index.title` in the category `posts`. A key with one segment goes
into `general`. The `scope:` and `count:` options are included in the stored
name (`posts.index.title.one` / `.other`).

Translators then open `/translation_center`, pick the language they are
translating to, and add translations. A key is *untranslated* with no
translations in a language, *pending* with translations but none accepted,
and *translated* once one is accepted.

With `i18n_source: db`, `I18n.t` answers from the accepted translation in the
database, interpolating `%{name}` from the options and falling back to the
`default:` option. A key with nested keys returns a hash of their
translations. Pass `yaml: true` to read from yaml anyway.

### Import and export

```bash
bin/rails translation_center:yaml2db       # yaml -> db, all languages
bin/rails translation_center:yaml2db[ar]   # one language
bin/rails translation_center:db2yaml       # db -> config/locales/<lang>.yml
bin/rails translation_center:synch         # asks before clearing the db, then both
```

`db2yaml` writes only accepted translations, and overwrites
`config/locales/<lang>.yml`. Admins can run both from the dashboard's
Controls section too.

![Dashboard controls](samples/controls_shot.png)

### Inspector

The inspector marks keys on your app's own pages with a badge that links to
the key in the translation center. Set `inspector` to `all` to mark every
key, or `missing` to mark only keys with no translation. Then load its
assets in your app. They need Sprockets and jQuery:

```css
/* app/assets/stylesheets/application.css */
/*= require translation_center/inspector */
```

```js
// app/assets/javascripts/application.js
//= require jquery
//= require translation_center/inspector
```

With `inspector: all`, translations come back from `I18n.t` wrapped in a
`<span class="tc-inspector-key">`. The translation inside the span is
HTML-escaped, except for keys ending in `_html`, following the Rails
convention.

![Inspected keys](samples/inspector_shot.png)

### Adding a language

```bash
bin/rails generate translation_center:add_lang es pt-BR
bin/rails db:migrate
```

Then add the languages to `config/translation_center.yml`. Hyphenated
locales get an underscored column (`pt_br_status`). A language that already
has a column is skipped.

## Structure

```
app/controllers/translation_center/   categories, translation keys, translations, dashboard (center)
app/models/translation_center/        Category, TranslationKey, Translation, ActivityQuery
app/views/translation_center/         HAML pages and the .js.haml responses the UI's Ajax calls render
app/assets/                           the engine UI (jQuery, Bootstrap 2) and the inspector
lib/translation_center.rb             configuration loading
lib/translation_center/engine.rb      the hooks into Active Record, Action View and I18n
lib/translation_center/translation_helpers.rb    the I18n backend hook and the inspector markup
lib/translation_center/translations_transfer.rb  yaml2db and db2yaml
lib/generators/translation_center/    install and add_lang
spec/dummy/                           a Rails 8 app with Devise that the specs run against
```

The engine prepends a module to `I18n::Backend::Base#translate`, which is
where keys are recorded and database translations are served. A second
module, prepended to Action View's translation helper, adds the inspector's
attributes to Rails' "translation missing" span. Each key stores its status
in one column per language (`en_status`, `de_status`, ...), which is why
adding a language needs a migration.

## Development

```bash
bundle install
bundle exec rspec
```

The specs run against `spec/dummy` with SQLite and need nothing else. To run
them on Rails 8.0:

```bash
BUNDLE_GEMFILE=gemfiles/rails_8_0.gemfile bundle install
BUNDLE_GEMFILE=gemfiles/rails_8_0.gemfile bundle exec rspec
```

To look at the UI, start the dummy app and sign up at `/users/sign_up`:

```bash
cd spec/dummy
bin/rails db:prepare
bin/rails server
```

Its development config enables the center with `inspector: all`.

## Screenshots

These are from the original project; the UI has not changed.

| | |
| --- | --- |
| Categories | ![Listing categories](samples/categories_screen.png) |
| A key's translations | ![A translation key](samples/many_translations.png) |
| Accepting a pending translation | ![Accept pending](samples/accept_pending.png) |
| Dashboard | ![Dashboard](samples/dashboard.png) |
| Activity | ![Activity](samples/activity.png) |

## Credits and license

Translation Center was created and maintained by
[BadrIT](https://github.com/BadrIT). Mohamed Magdy started the RSpec suite;
Islam Elsayed contributed the Rails 4 upgrade and test coverage upstream
(BadrIT/translation_center#65) and did the Rails 8 port in this repository.

MIT. See [MIT-LICENSE](MIT-LICENSE).
