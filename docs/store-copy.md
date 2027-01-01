# Store copy record

Read on 2027-01-01. Character counts are recorded per locale before sending, as
the description floor rule requires.

| Field | Locale | File | Characters | Floor / cap |
| --- | --- | --- | --- | --- |
| Play full description | en-US | `fastlane/metadata/android/en-US/full_description.txt` | 3075 | 2500-3900 |
| Play full description | ar-SA | `fastlane/metadata/android/ar-SA/full_description.txt` | 2660 | 2500-3900 |
| Apple description | en-US | `store/apple/en-US/description.txt` | 3075 | 1800-3500 |
| Apple description | ar-SA | `store/apple/ar-SA/description.txt` | 2660 | 1800-3500 |
| Apple keywords | en-US | `store/apple/en-US/keywords.txt` | 98 | <= 100, no spaces, no repeats |
| Apple keywords | ar-SA | `store/apple/ar-SA/keywords.txt` | 99 | <= 100, no spaces, no repeats |
| Apple name | en-US | `store/apple/en-US/name.txt` | 25 | <= 30 |
| Apple name | ar-SA | `store/apple/ar-SA/name.txt` | 27 | <= 30 |
| Apple subtitle | en-US | `store/apple/en-US/subtitle.txt` | 30 | <= 30 |
| Apple subtitle | ar-SA | `store/apple/ar-SA/subtitle.txt` | 27 | <= 30 |
| Play title | en-US | `fastlane/metadata/android/en-US/title.txt` | 25 | <= 30 |
| Play title | ar-SA | `fastlane/metadata/android/ar-SA/title.txt` | 27 | <= 30 |

Primary keyword front-loaded in the first 200 characters of both Play
descriptions: "Learn German from Arabic" / "تعلّم الألمانية بالعربية".
The keyword research and the competitor study are in `docs/competitors.md`.
