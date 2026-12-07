# iPhone Shortcut setup (web / home-screen version only)

**You don't need this if you use the native app from this repo.** The native app reads Apple Health on its
own. This Shortcut is for the Safari / home-screen version at https://windsorbrooks.github.io/shadow-fitness/,
which can't read Apple Health directly.

The app reads these keys (names must match exactly):
`sleepStart`, `sleepEnd` (format `yyyy-MM-dd'T'HH:mm`, e.g. `2026-12-07T05:45`), `sleepMins` (or `sleepHours`),
`steps`, `activeCal`, `restingCal`. Any subset works.

Example: `sleepStart=2026-12-06T22:30&sleepEnd=2026-12-07T05:45&sleepMins=410&steps=8400&activeCal=380&restingCal=1650`

## Build the shortcut (about 10 minutes, once)

Apple renames Shortcuts actions between iOS versions, so the names below may read slightly differently on your phone.

1. Open **Shortcuts**, tap **+**, and name the new shortcut **Shadow Fitness Health**.
2. **Sleep samples:** add **Find Health Samples**. Filters: Type is **Sleep**, Start Date is in the last **1 day**, Value is **Asleep**,
   End Date is **today**. If you don't see a Value filter, skip it.
3. **Bedtime:** sort the samples by **Start Date, Oldest First** (the sort option on that action, or a **Sort** action). Add **Get Item from List**
   (First Item), then **Get Details of Health Sample** (Start Date), then **Format Date** (Custom: `yyyy-MM-dd'T'HH:mm`). Rename the result **SleepStart**.
4. **Wake time:** on the same samples, sort by **End Date, Latest First**, then First Item, then Get Details (End Date), then Format Date with the same custom format.
   Rename it **SleepEnd**.
5. **Optional, more accurate:** on the samples, use **Get Details of Health Sample** (Duration), then **Calculate Statistics** (Sum).
   Shortcuts may give seconds, so divide by 60. Name it **SleepMins**. If you skip this, the app uses wake time minus bedtime.
6. **Steps:** **Find Health Samples** with Type **Steps** and Start Date **today**, then **Calculate Statistics** (Sum). Name it **Steps**.
7. **Calories:** **Find Health Samples** with Type **Active Energy** (may read "Active Calories") and Start Date **today**, then Sum. Name it **ActiveCal**.
   Do the same with **Resting Energy** and name it **RestingCal**.
8. Add a **Text** action containing exactly the line below, tapping each `[...]` and inserting the matching variable:
   `sleepStart=[SleepStart]&sleepEnd=[SleepEnd]&sleepMins=[SleepMins]&steps=[Steps]&activeCal=[ActiveCal]&restingCal=[RestingCal]`
9. **For the home-screen app (recommended):** add **Copy to Clipboard** with that Text. Run the shortcut, open Shadow Fitness
   from your Home Screen, open **Setup & Shortcut** (on the Sleep or Health card), go to **Import**, and tap **Paste from clipboard**.
10. **Safari only:** instead of Copy to Clipboard, add **Open URLs** with `https://windsorbrooks.github.io/shadow-fitness/?[Text]`.
    The data goes into **Safari's** copy of the app, not the Home Screen app's, because iOS keeps their storage separate.

The first run asks you to allow the shortcut to read Health data. Tap **Allow**.

## Run it every morning

Open **Shortcuts**, go to the **Automation** tab, tap **+**, and pick **Time of Day** (for example 6:00 AM daily) or **Wake Up**.
Choose **Run Immediately** (or turn off "Ask Before Running"), then pick **Shadow Fitness Health**. The clipboard method can't open
the app for you, so you'll still tap **Paste from clipboard** once each morning.

## Backup: manual entry

On the Sleep card, log bedtime and wake time by hand. On the Health card, type today's steps (or tap **+1,000**). These entries
earn the same XP: +15 for hitting your sleep target, +8 for your step goal, and +8 for your active-calorie target, once per day.

These steps mirror the in-app guide under **Setup & Shortcut**, which was being finalized at the time of writing. If the app's
wording differs, follow the app.
