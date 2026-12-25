# Launch checklist

Everything here needs you, because it involves your identity, your bank details or Apple's agreements. You can do all of it in a browser on Windows. No Mac needed.

Never paste the key from step 5 into a chat, an issue or a file in this repository.

## 1. Join the Apple Developer Program

[Enroll](https://developer.apple.com/programs/enroll/) as an individual ($99 a year). Your legal name appears as the seller on the App Store. Turn on two-factor sign-in for your Apple Account first, and type your name exactly as it is on your ID.

Do this before anything else. Approval often takes a day or two, but developers have [reported waits of weeks](https://developer.apple.com/forums/thread/822540) in 2026. If it's still pending after three days, contact Apple Developer Support.

Skip this if you already have an account.

## 2. Sign the paid agreement

In [App Store Connect](https://appstoreconnect.apple.com), open **Business** and accept the Paid Apps agreement. Add your bank account and tax form. The in-app purchase won't work until this shows **Active**, so do it first.

Then join the [Small Business Program](https://developer.apple.com/app-store/small-business-program/). It lowers Apple's cut from 30% to 15%.

## 3. Turn on the website

In this repository, open **Settings > Pages**. Choose **Deploy from a branch**, then `main` and `/docs`. After a minute, check that these open:

- https://alecjhalpin.github.io/dawnsong/privacy.html
- https://alecjhalpin.github.io/dawnsong/support.html

Pages on a free GitHub plan needs a public repository. If you make the repository private, host the `docs` folder somewhere else first and update the addresses in `Dawnsong/UI/PaywallView.swift` and `fastlane/metadata/en-US`.

## 4. Create the app

1. At [Identifiers](https://developer.apple.com/account/resources/identifiers/list), register an App ID named Dawnsong with the explicit bundle ID `com.alechalpin.dawnsong`. This ID can't change after launch.
2. In App Store Connect, open **Apps > + > New App**. Use:
   - Platform: iOS
   - Name: `Dawnsong: Bird Logic Puzzles`
   - Language: English (U.S.)
   - Bundle ID: the one above
   - SKU: `dawnsong`
3. Under **Pricing and Availability**, set the price to Free and pick your countries.

## 5. Connect this repository to Apple

1. In App Store Connect, open **Users and Access > Integrations > App Store Connect API**. Create a team key with the **Admin** role, which cloud signing needs. Download the `.p8` file. Apple lets you download it only once.
2. In this repository, open **Settings > Secrets and variables > Actions** and add four secrets:

| Secret | Value |
| --- | --- |
| `ASC_KEY_ID` | The key's ID |
| `ASC_ISSUER_ID` | The issuer ID above the key list |
| `ASC_KEY_P8` | The whole text of the `.p8` file |
| `TEAM_ID` | Your 10-character Team ID, from [Membership details](https://developer.apple.com/account#MembershipDetailsCard) |

## 6. Create the purchase

In your app, open **Monetization > In-App Purchases** and add one:

- Type: Non-Consumable
- Reference name: `Full Flock`
- Product ID: `com.alechalpin.dawnsong.fullflock` (must match exactly)
- Price: $6.99
- Display name: `Full Flock`
- Description: `All habitats, endless boards, more hints`
- Family Sharing: on (it can't be turned off later)
- Review screenshot: `fastlane/review/paywall.png`

## 7. Upload

In **Actions > Release**, choose **Run workflow** and keep the defaults. It uploads the build, the listing text and the screenshots.

If the run stops with "The job was not acquired by Runner", GitHub had no free Mac. Nothing was uploaded, so choose **Re-run failed jobs**.

If the signing step fails, or Apple emails you about an invalid signature, run it again with **signing: certificate** and **what: build**.

The build appears under **TestFlight** once Apple has processed it, usually within an hour. Install the TestFlight app on your iPhone and play it before you submit. Check these:

- [ ] The sounds. Nobody has listened to them on a real device yet.
- [ ] Solving a board from start to finish
- [ ] Buying the Full Flock. TestFlight purchases are free.
- [ ] Restore purchase, after deleting and reinstalling
- [ ] The daily reminder

## 8. Submit for review

On the version page, pick the build, attach the Full Flock purchase, and fill in:

| Question | Answer |
| --- | --- |
| Privacy | Data Not Collected |
| Age rating | None or No for everything |
| Contains ads | No |
| Copyright | `2026` and your legal name |
| Sign-in required | No |
| Export compliance | Already answered in the app |
| Release | Manually, so you choose the day |

**Review notes to paste:**

> Dawnsong is an offline logic puzzle game. No account is needed. The one in-app purchase, Full Flock, is a non-consumable. To see it, tap "Unlock the Full Flock" on the Today tab. The first three habitats and the daily puzzle are free.

If you want to sell in the EU, Apple also asks you to declare whether you are a trader. Traders must show an address, phone number and email on the store page.

Then press **Add for Review**. Reviews usually run slower in late December.
