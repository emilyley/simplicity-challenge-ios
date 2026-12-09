# The Simplicity Challenge® for iPhone

The native iPhone app for The Simplicity Challenge® by Simplified. One task a day, 15 minutes or less, $0, matched to the season. The look follows the marketing site: the light blue family with navy, Butler and Brandon type, the big Simplified logo, pinstripes and scallops, and green only for "done".

## What's in it

Design approved Dec 9, 2026 (build 4). Each day has its own Happy Stripe color (12 colors in rainbow order, Jan 1 = navy).

- **Launch**: the logo and a week of checks in the daily colors.
- **First launch**: Welcome (365 new tasks, 15 minutes, $0 required), an optional first name ("Hi, Emily" on Me), and a reminder time.
- **Day 1 is free**: a real task (in medium pink) before any payment, then the free week offer. "Not now" shows a calm locked Today, no pop-ups.
- **Today**: the task for today's date, the same for everyone (a fixed 365-day calendar; Feb 29 only in leap years). Mark it done, Save for later and a 15-minute timer, with the product strip (navy Shop button) pinned above the tabs. Long tasks get a slightly tighter card so every day fits with no scrolling. After it's done: confetti, "Look at you go.", Share to Stories (an all-navy story card) and "Catch up in My Tasks". Tomorrow stays locked.
- **My Tasks**: two lists, "Saved for later" (anything not done since you joined) and "Done", oldest first.
- **Challenges**: four 10-day packs, separate from the 365 (Holiday Prep pink, Spring Cleaning chartreuse, Summer Prep carolina, Back to School azure). "Together March 1–10, or anytime". Finishing one sticks its sticker into your book and shows the TREATYOURSELF10 coupon (10% off, once per customer, 2027). Finished packs reset on January 1 ("Do it again" anytime).
- **Me**: the sticker book. 12 stickers earned automatically: first task, 7/30/100-day streaks, 10 tasks, two secret fun days (National Pineapple Day Jun 27, National Simplicity Day Jul 12; the day or the next), 2027 Wrapped (coming with the year in review), and one per pack. Settings and Membership below.
- **Settings**: Shop Simplified, membership, reminder time, streak on/off, pause (1 week, 1 month or until I'm ready), iCloud sync, your name, invite a friend, Follow @simplified, Help (Ask Simplified). Preview tools at the bottom in TestFlight builds.
- **Welcome back** after 3+ days away: "no catching up required."

The screen-by-screen design lives on the screen map board (ask Claude for the link).

## Updating the tasks

Tasks come from the Task Calendar sheet ("365 Calendar" tab, one row per date, Jan 1 to Dec 31 plus Feb 29).

1. Download the tab as CSV and save over `content/calendar-365.csv` (and the "Upgrade Backups" tab over `content/upgrade-backups.csv`).
2. Run `python3 tools/build_tasks.py`, then `python3 tools/validate_tasks.py`.

The 365 days are only Simplicity Challenge tasks. The four challenge packs (Spring Cleaning, Summer Prep, Back to School, Holiday Prep) are separate: they live in `content/challenge-packs.csv` (same columns, label "Holiday Prep · Day 1" and so on), start anytime from the Challenges tab, and never show on Today or as the free first task. The build stops if a pack day is still on the 365 calendar. Pack colors and blurbs are at the top of `tools/build_tasks.py`.

## Try it on your Mac (about 15 minutes the first time)

You need a Mac with **Xcode** (free in the Mac App Store).

1. On this repo's GitHub page, click the green **Code** button, then **Download ZIP**, and unzip it. (Or open it with GitHub Desktop.)
2. Double-click **SimplicityChallenge.xcodeproj**. Xcode opens it and downloads RevenueCat by itself the first time (give it a minute).
3. At the top of the Xcode window, pick an iPhone simulator, like **iPhone 16**.
4. Press the **▶ Play** button. The app opens in a pretend iPhone on your screen.

It starts in **Preview mode**: the membership screen shows, and "Start my free week" lets you in without charging anything.

**Preview tools.** In test builds, the bottom of the **Me** tab has buttons to pretend it's a different date, show the welcome back and free week screens, end the preview membership, replay onboarding, and reset everything.

The app uses the **iCloud (key-value storage)** capability (file `SimplicityChallenge.entitlements`). With **Automatically manage signing** on, Xcode turns it on for the App ID by itself. If signing shows an error about it, go to **Signing & Capabilities** and click **Try Again**.

### On your own iPhone

1. Plug your iPhone into the Mac.
2. In Xcode, click **SimplicityChallenge** at the top of the left sidebar, then **Signing & Capabilities**, and choose your team under **Team** (sign in with your Apple ID if asked).
3. Pick your iPhone at the top of the window and press ▶.

## Shop picks when something sells out

Each task's optional upgrade has backups from the sheet's "Upgrade Backups" tab: another colorway first, then a product that does the same job, then the house default (the newest planner). The app checks stock on emilyley.com when the task shows, and if the shop can't be reached it shows the day's product. To update: download the tab as CSV over `content/upgrade-backups.csv` and run `python3 tools/build_tasks.py`. Product links and photos come from `content/shop-catalog.json`.

**Dated planners and calendars stay current on their own.** Once a day the app reads the shop's public product list (emilyley.com/products.json). A product whose link starts with a year ("2027-…" for January to December, "2027-2028-…" for a school year, July to June) is never suggested once its year is over or more than half gone. Instead the app shows the newest edition of the same planner, the same print if there is one, otherwise the same planner in a new print. A school-year planner rolls to the next school-year planner, so the task's line still fits.

**Physical products only.** A task's upgrade is never a printable, a digital planner, a gift card, Frame TV art, or anything Printful makes (Shopify tag "printful", plus every tumbler) (Emily, Dec 9). The build leaves those out (a day falls to its first physical backup, or shows no product until the sheet is swapped), `validate_tasks.py` flags any that slip in, and the app skips them too, including backups, the Shopify-tagged default and the newest-edition swap.

**House default** (shown when everything else is sold out), first match wins:
1. Any in-stock product tagged `app-default` in Shopify (as long as its year isn't more than half gone). Add or remove the tag to change it, no app update needed.
2. The file at `remoteConfigURL` in `AppConfig.swift`, if one is ever hosted.
3. The newest in-stock Simplified planner for today's date: Spiral Weekly first, then any weekly, then any. Between a calendar-year and a school-year edition, it picks the one starting closest to today (next year's planner in December, the new school-year planner in summer).
4. The planner in tasks.json (only used offline).

New planners need their links to start with the year, as they do now (e.g. `2028-spiral-weekly-simplified-planner-…`).

## Promo codes

Me and the paywall have a small "Redeem code" link that opens Apple's own code screen. Make codes in App Store Connect → the app → Subscriptions → a subscription → Offer Codes (e.g. a custom code like SIMPLIFIED30 for an influencer, or one-time codes). RevenueCat picks up the redemption automatically.

## Notifications

- **Daily reminder** (Me → Daily reminder): a note on the phone each morning naming that day's task. On a pack's opening day (Spring Cleaning Mar 1, Summer Prep Jun 1, Back to School Aug 1, Holiday Prep Dec 1) it says "Spring Cleaning opens today!" and still names that day's task. Packs can be started any day; the opening day is just when everyone's invited in.
- **Simplified news** (Me → Simplified news): opt-in pushes for launches and new challenges, sent from the OneSignal dashboard. Nobody gets these unless they switch it on (Apple's rule). People with the daily reminder off but news on still get the pack opening-day note.

Simplified news is built but switched off in v1: the OneSignal package isn't added yet, so the toggle stays hidden and nothing extra is in the app. Before turning it on, update the privacy policy and the App Privacy answers in App Store Connect (OneSignal stores a device ID for people who opt in). To turn it on (about 20 minutes):
0. In Xcode, go to **File → Add Package Dependencies**, paste `https://github.com/OneSignal/OneSignal-XCFramework`, and add **OneSignalFramework**. Then go to **Signing & Capabilities → + Capability → Push Notifications**.
1. Make a free account at onesignal.com, then **New App**, name it "The Simplicity Challenge", and pick **Apple iOS (APNs)**.
2. In Apple's developer site (Account Holder login), go to **Certificates, Identifiers & Profiles → Keys → +**, tick **Apple Push Notifications service (APNs)**, and download the .p8 key. You can download it only once, so keep it safe.
3. Upload that .p8 to OneSignal with the **Key ID**, your **Team ID** and the bundle ID `com.emilyley.simplicitychallenge`.
4. Copy the **OneSignal App ID** into `oneSignalAppID` in `AppConfig.swift`. The switch appears in Me.

To send one: in OneSignal, go to **Messages → New Push**, choose **Subscribed Users**, write a title and message, then **Send** or schedule it.

## Before it can go in the App Store

**Submission build:** in `AppConfig.swift` set `showTestTools = false` and bump the build number. Apple's reviewers run in the test environment too, so otherwise they'd see the Preview tools. (TestFlight builds keep it `true`, which gives Me → Preview tools → **Start over** to replay the first-time journey.)

1. **Apple Developer Program** ($99/year) at developer.apple.com, enrolled as Simplified/Emily Ley.
2. **App Store Connect**: create the app, then two auto-renewing subscriptions in one group: annual ($29.99) and monthly ($3.99), each with a **1-week free trial** introductory offer. Prices people pay are set here, not in the code.
3. **RevenueCat** (free to start): create a project, connect it to App Store Connect, add both products, entitlement `the_simplicity_challenge_pro`, default offering with `$rc_annual` (sc_yearly) and `$rc_monthly` (sc_monthly). `SimplicityChallenge/App/AppConfig.swift` uses the Test Store key (`test_...`) in Debug builds and the App Store key (`appl_...`) in Release (TestFlight/App Store).
4. Fill in the **Terms** and **Privacy** links in `AppConfig.swift` (Apple requires both on the membership screen).
5. Replace the placeholder app icon (`Resources/Assets.xcassets/AppIcon`) with a final 1024×1024 design.
6. **iCloud sync**: in Xcode, Signing & Capabilities, add **iCloud** and tick **Key-value storage**. (Without it the app still works; progress just stays on one phone.)
7. **Font license**: Brandon Grotesque and Brandon Text are commercial fonts. Check that Simplified's license covers embedding in an app (it's often a separate "app" license). Butler and Caveat are free to use.

## Changing things later

All the easy switches are in **`SimplicityChallenge/App/AppConfig.swift`**:

| Setting | What it does |
| --- | --- |
| `streaksOnByDefault` | Streaks start on (people can turn them off in Me). |
| `appStoreURL` | The App Store link used in Share to Stories and Invite a friend. Fill in once the app exists. |
| `facebookAppID` | Needed for one-tap Share to Instagram Stories (free at developers.facebook.com). Until then, sharing uses the iPhone share sheet. |
| `challengesOnlyOnTheirDates` | `false` (Emily's pick): any challenge can be started anytime. `true`: challenges only on their dates, later days locked. |
| `allowWorkingAhead` | `true` (Emily's pick): after today's task, offer tomorrow's early. `false`: one task a day. |
| `defaultReminderHour` / `Minute` | The suggested reminder time on first launch. |
| `fallbackAnnualPrice` etc. | Only shown if the App Store can't be reached. |

**Updating the tasks.** The whole calendar is one file: `SimplicityChallenge/Resources/tasks.json`, built from the sheet (see "Updating the tasks" above). Today's task is the row for today's date on the phone. Test any date in a test build with Me → Preview tools → "Pretend today is".

## How it's built (for a developer)

SwiftUI, iOS 18+, iPhone only, light mode. No server: progress is stored on the device by calendar date (`2026-12-01`), so task edits never scramble anyone's history. RevenueCat via Swift Package Manager. Reminders are local notifications, scheduled 30 days ahead with each day's task as the message, and refreshed whenever the app opens. Paused days never break a streak.

```
SimplicityChallenge/
  App/        AppConfig (switches), app entry, router
  Model/      ChallengeTask, Season, ChallengeCalendar (date -> task), drops
  Store/      ProgressStore (done, saved, streaks, pause)
  Services/   SubscriptionManager (RevenueCat), ReminderScheduler
  Theme/      colors, fonts, pinstripes, scallops, buttons
  Views/      Today, My Days, Seasons, Me, onboarding, paywall, sheets
  Resources/  tasks.json, fonts, logo, app icon
```
