# Art still to come from Musa

The build lane does not generate these: the issue gives the icon to the image
design model and Musa owns the icon and the feature graphic. Everything below
is what this app needs, at the exact sizes, so a posted candidate can be
derived and installed without another round of questions.

## 1. App icon (one master, 1024x1024)

- Flat standard: one large simple symbol, two or three colours, strong value
  contrast, no shadows, no gloss, no gradients, no texture, unmistakable at
  40-48 px, a stranger names the app's purpose from the icon alone.
- It must say "German for Arabic speakers" at a glance.
- Format: square PNG, **1024x1024, no transparency** (the App Store rejects an
  alpha channel on the marketing icon). RGB is fine.
- Where to put it: post the PNG on the issue, or commit it to the branch and
  name the path.

Installing it is one command and produces every size the app ships:

```
python3 tools/install_icon.py path/to/icon-1024.png
```

That writes:

| Target | Sizes |
| --- | --- |
| Android launcher | 48, 72, 96, 144, 192 px (`android/app/src/main/res/mipmap-*`) |
| iOS AppIcon set | 20, 29, 40, 58, 60, 76, 80, 87, 120, 152, 167, 180, 1024 px (`ios/Runner/Assets.xcassets/AppIcon.appiconset`) |
| Store listings | `store/icon-1024.png`, `store/icon-512.png` |
| In-app copy | `assets/icons/icon.png` |

## 2. Play feature graphic (one per language)

- 1024x500 PNG, no transparency, no price, no "free", no discount wording.
- `en`: English text if any; `ar`: Arabic text only (simple Fusha, Latin digits).
- Target paths: `store/screenshots/graphics/feature-en.png`,
  `store/screenshots/graphics/feature-ar.png`.

## 3. Store screenshots (done from the app's own screens)

Captured from the real app by `test/store_screenshots_test.dart` and composed by
`store/screenshots/tools/make_banners.py`:

| Store | State |
| --- | --- |
| Apple iPhone | 10 frames per locale at 1290x2796 in `store/screenshots/app-store/{en,ar}` |
| Apple iPad | 10 frames per locale at 2064x2752 in `store/screenshots/ipad/{en,ar}` |
| Apple header | 3840x1646 per locale in `store/screenshots/app-store-header` |
| Apple search | 3840x2560 per locale in `store/screenshots/search-ads` |
| Play phone | 8 frames per language in `store/screenshots/google-play/{en,ar}` |
| Play feature graphic | 1024x500 per language (item 2, from Musa) |
| Play icon | 512x512 (derived from the master by `tools/install_icon.py`) |

No frame shows a price, the word "free"/"مجاني", a discount or a paywall.
