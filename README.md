# Sakinah for iPhone

Personal offline reader and ambient mixer for iOS 16+. The library includes all 114 chapters in Arabic and English. Use Listen → Haitham Al-Dokhin → choose a chapter → Read. Tap the heart or playlist button to save chapters. Open Ambient mixer to play six field recordings independently. Under Downloads, you can import independently permitted numbered local Al-Dokhin files. Quran Central prohibits external apps from fetching its recordings (see CREDITS.md). Reopen Sakinah in airplane mode to check persistence. Test locked play/pause and automatic advance with two permitted consecutive tracks.

## 1. Put the source on GitHub

1. On Windows, download and open [GitHub Desktop](https://desktop.github.com/). Click **Sign in to GitHub.com** and finish the browser sign-in.
2. In GitHub Desktop click **File → New repository**. Enter **Sakinah** as the name. Choose a local parent folder such as Documents under **Local path**. Click **Create repository**.
3. Click **Repository → Show in Explorer**. Keep that window open.
4. In a second Explorer window, right-click the provided **Sakinah-Source.zip → Extract All → Extract**. Open the extracted folder containing **project.yml**. Select all its contents, including **.github**, and copy them into the repository window from step 3. In that window, **project.yml**, **App** and **.github** should sit next to one another. If needed, enable **View → Show → Hidden items** to see .github.
5. Back in GitHub Desktop, the **Changes** tab should list **.github/workflows/build.yml**. Type **First iPhone build** into **Summary**, then click **Commit to main**.
6. Click **Publish repository**. Leave **Keep this code private** checked and click **Publish repository**. Choose **Repository → View on GitHub**.

## 2. Build and download the IPA

1. The private repository uses your account’s included Actions allowance. Before running, check your GitHub profile menu → **Settings → Billing and licensing** for remaining included usage. If the allowance is exhausted, wait for it to reset to keep this free. [GitHub Actions billing](https://docs.github.com/en/actions/concepts/billing-and-usage)
2. In the repository, click **Actions**. Enable workflows if prompted. Select **Build Sakinah** in the left column. Click **Run workflow**, leave the default branch selected, and click the green **Run workflow** button.
3. Refresh the page and click the new **Build Sakinah** run. Wait for a green check. If it turns red, open **iphone**, expand the first red step and copy its first error message.
4. Scroll to **Artifacts** in the run summary and click **Sakinah-iPhone**. In Downloads, right-click that ZIP and choose **Extract All → Extract**. The file you give Sideloadly is **Sakinah.ipa** inside it.

## 3. Install from Windows

1. Open [Sideloadly](https://sideloadly.io/) and click **Windows**. Its download dialog links the required web installers for iTunes and iCloud. Follow the dialog’s instructions for your PC, then install and open Sideloadly.
2. Connect the unlocked iPhone with a USB data cable. Tap **Trust** on the phone if prompted and enter the phone passcode. Select your iPhone in Sideloadly’s device list. If it is missing, open iTunes and confirm the phone appears there.
3. Drag **Sakinah.ipa** into Sideloadly. Enter your Apple ID in the app, leave signing options at their defaults and click **Start**. Complete Apple authentication in the sign-in prompts. Wait for **Done**.
4. If iOS reports **Untrusted Developer**, open **Settings → General → VPN & Device Management**. Under **Developer App**, tap your Apple ID and follow the trust or verification prompts. Keep internet access on for verification.
5. If prompted for **Developer Mode**, open **Settings → Privacy & Security → Developer Mode**, switch it on, tap **Restart**, then confirm **Turn On** after restart. The setting may first appear after the installation attempt. [Sideloadly FAQ](https://sideloadly.io/faq)
6. Tap **Sakinah** on the Home Screen. Open a chapter and switch to **Read**.

Free Apple ID signatures last seven days. To refresh manually, reconnect your phone and install over the existing copy with the same Apple ID and bundle settings. [Sideloadly signing and refresh](https://sideloadly.io/)
