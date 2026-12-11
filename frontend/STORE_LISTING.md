# Store listing (ASO)

The text for both store pages lives next to each platform, in the folder
layout fastlane uses, so it can be pasted by hand or uploaded with
`fastlane supply` / `fastlane deliver`.

| Store | Folder | Languages |
|---|---|---|
| Google Play | `android/fastlane/metadata/android/<lang>/` | `en-US`, `hi-IN`, `en-GB`, `de-DE`, `fr-FR`, `es-ES`, `it-IT`, `nl-NL`, `pl-PL`, `pt-PT`, `tr-TR` |
| App Store | `ios/fastlane/metadata/<lang>/` | `en-US`, `hi`, `en-GB`, `de-DE`, `fr-FR`, `es-ES`, `it`, `nl-NL`, `pl`, `pt-PT`, `tr` |

`en-US` and `hi` are written for India (rupees, UPI). The European
languages and `en-GB` (used by the UK, Ireland and the rest of Europe when
their language is missing) are written for everyone else: any currency,
PayPal / Revolut links, phone numbers from any country. Each one says the
app itself is in English, so nobody expects a translated app.

## Where each file goes

**Play Console → Grow → Store presence → Main store listing**

| File | Field | Limit |
|---|---|---|
| `title.txt` | App name | 30 |
| `short_description.txt` | Short description | 80 |
| `full_description.txt` | Full description | 4000 |
| `changelogs/<versionCode>.txt` | Release notes (on the release) | 500 |

Other languages: *Manage translations → Add your own translations →* pick the
language (Hindi, English (United Kingdom), German, French, Spanish (Spain),
Italian, Dutch, Polish, Portuguese (Portugal), Turkish), then paste that
folder's files.

**App Store Connect → the app → the new version**

| File | Field | Limit | Needs a new version? |
|---|---|---|---|
| `name.txt` | Name (App Information) | 30 | yes |
| `subtitle.txt` | Subtitle (App Information) | 30 | yes |
| `keywords.txt` | Keywords | 100 | yes |
| `description.txt` | Description | 4000 | yes |
| `promotional_text.txt` | Promotional Text | 170 | no, edit any time |
| `release_notes.txt` | What's New | 4000 | yes |

Other languages: add each from the language menu at the top right of the version
page, then paste that folder's files. Name and subtitle are on the *App
Information* page, per language.

## Rules (a listing can be rejected for these)

- No other app's name anywhere (e.g. "Splitwise"), not even in keywords.
- No "best", "#1", "free" or emoji in the title / name.
- App Store keywords: commas, no spaces after them, and no word that is already
  in the name or subtitle (it is counted anyway).
- Only claim what the app does. Update the text when a feature changes.
- Listing in a language the app isn't in is allowed; say so (every European
  listing ends with "The app is in English" in its language).
- PayPal / Revolut are named only in descriptions (what the app links to),
  never in keywords.

## After it goes live

- Watch Play Console → *Store performance* and App Store Connect →
  *App Analytics* for 2–4 weeks before changing keywords again.
- Reply to reviews, especially low ratings.
- The app asks for a rating by itself (see `lib/core/services/review_prompt.dart`):
  after 3 saved expenses / payments, at least 3 days after the first, at most
  once every 120 days and 3 times in all. Account → *Rate KharchaSplit* opens
  the store page.
