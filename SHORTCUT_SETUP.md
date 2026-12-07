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

## Run the Shortcut automatically every morning

This is only for the home-screen / Safari app. The native app in this repo reads Apple Health on its own and needs
no Shortcut and no paste.

The Shortcut can copy Health data to the clipboard on its own, but iOS will not let a web app silently read the
clipboard. When you open Shadow Fitness, you still tap **Paste from clipboard** once. That is as automatic as the
web app can get.

**Health data is sealed while the iPhone is locked.** A 5:30 AM Time of Day run can fail or copy nothing if the
phone has been locked overnight. Prefer the alarm-stopped or **Waking Up** trigger, or a time just after you usually
unlock, then check once that the clipboard has data.

Apple renames these menus between iOS versions, so the labels below may read slightly differently on your phone.

1. Open **Shortcuts**, go to the **Automation** tab, and tap **+**. If the tab is empty, the button may say **New Automation**.
2. **Pick a trigger:**
   - **Time of Day:** set **5:30 AM**, **Repeat Weekly**, and tick Monday through Friday. Add a second automation for
     weekends if you want those mornings too.
   - Or **Alarm:** set to **Is Stopped** and the **Wake-up** alarm, so it runs when you stop the Sleep schedule alarm.
     A **Sleep** trigger set to **Waking Up** is the same idea if you use a Sleep schedule.
3. Choose **Run Immediately**, not **Run After Confirmation**, or the phone will wait for a tap while you sleep.
   On iOS 27 the same choice may be a **Confirm Before Run** switch, which you turn off. On iOS 26, swipe up if
   **Run Immediately** is just off the bottom of the Time of Day screen. On older iOS, turn off **Ask Before Running**
   if that is what you see. You can turn off **Notify When Run** (or **Notify** on iOS 27) if you do not want a banner
   each morning; keep it on while you test. Then tap **Next**.
4. Select the existing **Shadow Fitness Health** shortcut (its tile under My Shortcuts, not a generic Health or
   Shortcuts row), then tap **Done**.
5. In the Automation list, confirm the toggle next to it is on. If the automation itself says **Don't Run**, switch it
   back to **Run Immediately**. On iOS 27 the on-off control may be labeled **Automation**.
6. **First-run prompts:** run the shortcut once by hand while the phone is unlocked. iOS may ask the shortcut to read
   Sleep, Steps, Active Energy and Resting Energy. Tap **Allow**, and **Always Allow** if that is offered, so later
   runs are not blocked. When you later tap **Paste from clipboard**, iOS may also ask the app to paste or to access
   the clipboard. Allow that too.
7. **Test it:** unlock the phone, open the automation in the list, and run it (some versions show a play or test
   control; otherwise run the **Shadow Fitness Health** shortcut itself). Then open the home-screen app and tap
   **Paste from clipboard**. You should see last night's sleep and today's steps.

## Backup: manual entry

On the Sleep card, log bedtime and wake time by hand. On the Health card, type today's steps (or tap **+1,000**). These entries
earn the same XP: +15 for hitting your sleep target, +8 for your step goal, and +8 for your active-calorie target, once per day.

These steps mirror the in-app guide under **Setup & Shortcut**, which was being finalized at the time of writing. If the app's
wording differs, follow the app.
