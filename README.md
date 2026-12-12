# Duekeep

**[Download the APK](https://github.com/aymangam1/duekeep-app/releases/latest/download/duekeep-arm64.apk)** (Android 8 or newer, 64-bit ARM phones) · [All release notes](https://github.com/aymangam1/duekeep-app/releases/latest)

Duekeep is a phone app that tracks mobile lines and other subscriptions, shows how long is left, and reminds you before a date arrives. The interface is English, left to right. The data stays in a SQLite database on the phone. There is no account and no server.

The project is Flutter, so an iOS build can share the screens and the database later. Dialing USSD and reading Android's mobile-data counter are Android-only. On iOS those readings would be typed in by hand.

The app starts empty. Nothing is pre-filled except a short list of editable providers (see below). Prices are never guessed. Enter what you actually pay.

## Providers

Open **Settings → Manage providers** (or **Manage providers** on the Subscriptions tab or in the subscription form). A provider is a name, an optional manage or cancel page URL, and an optional category. Add, edit and delete them there. The first launch saves a few ordinary ones (ChatGPT, Claude, Cursor, Grok, Gemini, GoDaddy, Hostinger) that you can change or remove.

When you add a subscription you pick its provider from this list. The provider's link and category fill in for you. If your provider is missing, tap **Manage providers**, add it, then come back and pick it. Deleting a provider never breaks a subscription: it keeps the provider name and its links.

## Install the APK

1. Download `duekeep-arm64.apk` from the link at the top of this page.
2. On the phone, allow installs from your browser or file app (Settings → Apps → Special app access → Install unknown apps), then open the file.

Or from a computer, with USB debugging on:

```bash
adb install -r duekeep-arm64.apk
```

Android 8 or newer is required, because carrier USSD replies are only available from that version.

Upgrading: 1.0.2 installs over 1.0.1 and keeps your data. If you still have the original 1.0.0 build, uninstall it first. It was signed with a different key and its data is lost on uninstall. On the first start after upgrading from 1.0.0 or 1.0.1, the two example subscriptions those versions created are removed if you never edited them.

### Build it yourself

```bash
flutter pub get
flutter test
flutter build apk --release --split-per-abi --target-platform android-arm64
```

The APK is written to `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`. The Gradle build signs release builds with the debug key. To publish an APK that installs over earlier releases, re-sign it with `zipalign` and `apksigner` using your own release keystore, which must stay outside this repository.

## Permissions

| Permission | Why |
| --- | --- |
| Phone (`CALL_PHONE`, and phone state) | `TelephonyManager.sendUssdRequest` needs it to dial a balance or bundle code. The Lines screen and Settings have a **Grant permission** button. If Android has stopped showing the dialog, the button opens the app's system settings page instead. Phone state is used only to tell SIMs apart when Android still allows an ordinary app to see that. |
| Notifications | Local reminders before a renewal, an expiry, or a trial end. |
| Alarms and reminders (`SCHEDULE_EXACT_ALARM`) | Fires a reminder at the hour you chose, including while the phone is idle. On Android 12 and newer you turn this on under Settings → Apps → Duekeep → Alarms & reminders. If it stays off, Duekeep still schedules the reminder, but Android may deliver it late. |
| Usage access | `NetworkStatsManager` needs this special setting to count mobile data the phone used during the current billing cycle. It is not a normal popup. The **Open usage access settings** button opens the system Usage access screen. |
| Boot completed | After a reboot, Android starts the notification plugin's boot receiver, which restores scheduled reminders. The optional periodic refresh is a WorkManager job, which also survives reboot. |
| Internet, on debug builds only | Flutter adds this to debug builds so a debugger can attach. The release APK does not request it. Duekeep does not upload your data. Cancel and Renew open the provider's site in the browser. |

## Edit USSD codes

Open **Settings** and expand a carrier. Each line has four codes: balance, minutes, data, and mixes. The same code is dialed once even if you paste it into more than one box. An empty box is skipped. **Reset these codes** restores the defaults, and **Save settings** keeps your edits. They are included in a JSON backup.

Defaults, and what to try if a reply is only a menu:

| Carrier | Balance | Minutes, data, mixes | If the default is wrong |
| --- | --- | --- | --- |
| Vodafone | `*868*1#` | `*555#` | If `*868*1#` only opens a menu, try `*868#`. Vodafone lists a 20-piaster fee for a balance check. |
| e& (Etisalat) | `*555#` | Minutes and mixes `*838#`, data `*566#` | Off a bundle, balance is often `*888#` instead of `*555#`. |
| WE | `*550#` | `*414#` | Usage, including mixes when the plan has them, comes back on `*414#`. |
| Orange | `*100#` | `*100#` | One code is used for balance and usage. A menu with no numbers has to be typed in by hand. |

These follow Vodafone's own short-code page and the April 2025 My NTRA list (balance and consumption) as reported by Masrawy. Articles in Arabic sometimes print a code visually reversed, so `*868*1#` can look like `#1*868*`.

## What is automatic, and what you type

**Automatic when the phone and the carrier allow it**

- A foreground **Refresh** dials the codes, parses an Arabic or English reply, and fills balance, minutes, remaining data, and mixes when the wording is recognizable.
- Mobile data **used this cycle** comes from Android after you grant Usage access. The cycle window is the period that ends on the renewal date.
- Days left, monthly and yearly spend per currency, search, and category filters.
- Reminders at the lead times you set. The default is 3 days before, at 09:00, and a line or subscription can use several, such as 7, 3, and 1. They are scheduled again whenever you edit something, and the system restores them after reboot.
- JSON export and import.

**Always available by hand**

- Every reading on a line, including balance, minutes, data left, mixes, and data used.
- The plan, price, renewal date, and reminder days.
- Every subscription field, including the cancel and manage links. Picking a saved provider fills those links, and you can still edit them.

Refresh does not wipe a value it could not read. A blank field in the editor clears a value.

## Limits

- None of the four carriers publishes an API for balance or remaining bundles. USSD text is the only automatic source, and the wording differs by plan.
- Android allows only one USSD session at a time. Duekeep waits a couple of seconds between codes and gives each one 25 seconds.
- A background refresh is optional and off by default. Many phones block USSD unless the app is on screen, so the button is the path that works. A periodic run can also be billed by the carrier.
- Usage access counts bytes the phone sent and received on mobile data. It is not Vodafone's, e&'s, WE's, or Orange's remaining megabytes. On Android 10 and newer the system usually hides the SIM identity from ordinary apps, so the figure can be for the whole phone rather than one line.
- Some USSD replies arrive as a follow-up SMS instead of a session result. Duekeep does not read SMS. Copy the numbers into the line.
- Reminders that would already have fired are not sent late when you open the app. The next future reminder is kept.
- Spend totals do not convert currencies. One-time charges are left out of the monthly and yearly numbers. A weekly price is treated as 52 weeks a year. A custom cycle uses a 30-day month.

## Messages

Warnings and status messages have an X button and hide themselves after about 8 seconds.
