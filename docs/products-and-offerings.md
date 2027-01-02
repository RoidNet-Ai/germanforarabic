# Products and prices

Source of the price shape: `docs/competitors.md` (read 2027-01-01). The
competitors in this niche either give a free course with no subscription
(Sogda, Fenek, DW) or sell a paid course (GermanHof, DeutschBruecke). A learner
who wants an offline, Arabic-first app pays for convenience, not for the
lessons existing at all, so the price is kept under the cost of one lesson with
a teacher and the yearly plan is the value anchor.

| Product id | Type | Intended price | What it opens |
| --- | --- | --- | --- |
| `pro_monthly` | Monthly subscription | $3.99 / month | Everything, all ads removed |
| `pro_yearly` | Yearly subscription | $14.99 / year | Everything, all ads removed |
| `pro_lifetime` | One-time purchase | $24.99 once | Everything, all ads removed |
| `pro_yrdisc` | Welcome discount, yearly | $9.99 first year | Same as yearly, first paywall close only |
| `pro_lifetime_discount` | Welcome discount, lifetime | $19.99 once | Same as lifetime, first paywall close only |

Entitlement: `pro`. Offerings: `default` (monthly, yearly, lifetime) and
`welcome` (the two discount products). The same ids and cadences are used on
Google Play, the App Store and RevenueCat.

## Free tier

35% of each section, capped at 100 items per section, whichever is reached
first. A rewarded ad opens 10 more questions or 1 more lesson. Pro opens
everything.

## Prices in the stores

Written into RevenueCat and the store records by the build lane where the store
records exist; see the final issue comment for what was created and what is
waiting on a store record.

## RevenueCat (created 2027-01-01)

- Project: Germanforarabic (`proj9355e574`)
- Apps: Germanforarabic Android (`app2aa90a0e87`, package com.roidnet.germanforarabic), Germanforarabic iOS (`appd37dfa62b7`, bundle com.roidnet.germanforarabic)
- Entitlement: `pro` (`entl3cd1736731`) with all 10 products attached (5 iOS, 5 Play with base-plan suffixes)
- Offerings: `default` (monthly, annual, lifetime) and `welcome` (yearly discount, lifetime discount)
- Public SDK keys embedded in the build (key_in_build): Android `goog_...`, iOS `appl_...`
- Play service account credentials and App Store Connect credentials are NOT configured on the RevenueCat apps yet.
