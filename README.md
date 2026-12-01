# The Simplicity Challenge® for iPhone

The native iPhone app for The Simplicity Challenge® by Simplified. One task a day, 15 minutes or less, $0, matched to the season. The look follows the marketing site: the light blue family with navy, Butler and Brandon type, the big Simplified logo, pinstripes and scallops, and green only for "done".

## What's in it

- **Today**: today's task card ("Winter · Day 4"), Mark it done, Save for later, the streak pill, a peek at tomorrow.
- **My Days**: every day of the season so far, open anytime. Totals for tasks done, your streak and minutes. Saved tasks at the top.
- **Seasons**: the four seasons with their themes. Tap one to see every task.
- **Me**: daily reminder time, streak on/off, pause (1 week, 1 month, or until I'm ready), invite a friend, membership, restore.
- **Big moments**: a welcome back after 3+ days away ("no catching up required") and an end-of-season celebration you can share.
- **Membership**: a 7-day free trial, then annual or monthly, through RevenueCat.
- **First launch**: a quick intro (1 task, 15 minutes, $0) and a reminder time picker.

## Try it on your Mac (about 15 minutes the first time)

You need a Mac with **Xcode** (free in the Mac App Store).

1. On this repo's GitHub page, click the green **Code** button, then **Download ZIP**, and unzip it. (Or open it with GitHub Desktop.)
2. Double-click **SimplicityChallenge.xcodeproj**. Xcode opens it and downloads RevenueCat by itself the first time (give it a minute).
3. At the top of the Xcode window, pick an iPhone simulator, like **iPhone 16**.
4. Press the **▶ Play** button. The app opens in a pretend iPhone on your screen.

It starts in **Preview mode**: the membership screen shows, and "Start my free week" lets you in without charging anything.

**Preview tools.** In test builds, the bottom of the **Me** tab has buttons to pretend it's a different date (to see other seasons), show the welcome back and season celebration screens, show the paywall again, and reset everything.

### On your own iPhone

1. Plug your iPhone into the Mac.
2. In Xcode, click **SimplicityChallenge** at the top of the left sidebar, then **Signing & Capabilities**, and choose your team under **Team** (sign in with your Apple ID if asked).
3. Pick your iPhone at the top of the window and press ▶.

## Before it can go in the App Store

1. **Apple Developer Program** ($99/year) at developer.apple.com, enrolled as Simplified/Emily Ley.
2. **App Store Connect**: create the app, then two auto-renewing subscriptions in one group: annual ($29.99) and monthly ($3.99), each with a **1-week free trial** introductory offer. Prices people pay are set here, not in the code.
3. **RevenueCat** (free to start): create a project, connect it to App Store Connect, add both products, create an entitlement called `premium` and an offering with an Annual and a Monthly package. Then paste RevenueCat's Apple API key into `SimplicityChallenge/App/AppConfig.swift` where it says `appl_REPLACE_ME`.
4. Fill in the **Terms** and **Privacy** links in `AppConfig.swift` (Apple requires both on the membership screen).
5. Replace the placeholder app icon (`Resources/Assets.xcassets/AppIcon`) with a final 1024×1024 design.
6. **Font license**: Brandon Grotesque and Brandon Text are commercial fonts. Check that Simplified's license covers embedding in an app (it's often a separate "app" license). Butler and Caveat are free to use.

## Changing things later

All the easy switches are in **`SimplicityChallenge/App/AppConfig.swift`**:

| Setting | What it does |
| --- | --- |
| `streaksOnByDefault` | Streaks start on (people can turn them off in Me). |
| `calendarStyle` | `.seasons` (four seasons) or `.yearRoundWithDrops` (daily all year, plus the four classic challenges as "drops": Jan 1 Original, Spring, Back-to-School, Dec 1 Holiday). |
| `defaultReminderHour` / `Minute` | The suggested reminder time on first launch. |
| `fallbackAnnualPrice` etc. | Only shown if the App Store can't be reached. |

**Updating the tasks.** The whole calendar is one file: `SimplicityChallenge/Resources/tasks.json` (the same format as the prototype). Once the Task Calendar sheet is approved, replace that file and rebuild. Run `python3 tools/validate_tasks.py` first to catch typos, missing steps or tasks over 15 minutes. Each season's list starts on its first day (Dec 1, Mar 1, Jun 1, Sep 1), one task per day in order.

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
