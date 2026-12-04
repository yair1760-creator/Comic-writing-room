# Comic Writing Room for iPhone and Mac

This folder is the native app. The website at the root of the repo is unchanged. The app shows that same writing room offline, inside the app.

Open this file in Xcode:

`apple/ComicWritingRoom.xcodeproj`

You do not need XcodeGen. `project.yml` only describes the same project if you later regenerate it.

The Development Team is blank on purpose. The bundle id is `com.yairhefetz.comicwritingroom`. There is no iCloud entitlement, so a free personal team can sign the app. iCloud sync is a stub in `ComicWritingRoom/Logic/WritingSyncStore.swift` and is not turned on.

## Before you start

1. Install Xcode 26 or 27 from the Mac App Store and open it once so it can finish installing.
2. On the iPhone, update iOS if Xcode asks you to. iOS 17 or later is enough.
3. Plug the iPhone into the MacBook. If the phone asks you to Trust This Computer, tap Trust and enter the passcode.

## Sign the app with your Apple ID

1. Double-click `apple/ComicWritingRoom.xcodeproj`.
2. If Xcode asks to update the project settings, click Update.
3. In the left sidebar, click the blue **ComicWritingRoom** project icon.
4. Under TARGETS, click **ComicWritingRoom** (not the tests target).
5. Open **Signing & Capabilities**.
6. Check **Automatically manage signing**.
7. In **Team**, choose your personal Apple ID. If it is not listed, open Xcode, then Settings, then Accounts, click the plus button, and add the Apple ID. Then come back and pick that team.
8. Leave the bundle id as `com.yairhefetz.comicwritingroom`. If Apple says that id is already in use, add a word at the end, such as `com.yairhefetz.comicwritingroom.yair`, and use the same id later.
9. Confirm **iCloud** is not in the capabilities list. Do not add it. The paid developer account is not active yet, and iCloud signing would fail on a free team. The Mac sandbox file does include outgoing network access. Leave that on. The web view needs it to draw the page, even though the page itself is inside the app.
10. The Mac build uses `Config/ComicWritingRoom.mac.entitlements` (App Sandbox, the file panel, and JavaScript). The iPhone build does not use that file. That is expected.

The red "Signing requires a development team" line goes away after the team is selected.

## Turn on Developer Mode on the iPhone

1. On the iPhone, open Settings.
2. Open Privacy & Security.
3. Scroll to Developer Mode and turn it on. If you do not see it, connect the phone and try Run once in Xcode, then look again. You can also search Settings for Developer Mode.
4. Restart the iPhone when it asks, then confirm that you want Developer Mode.

## Run it on the iPhone

1. In Xcode's toolbar, click the destination menu (next to the ComicWritingRoom scheme).
2. Under iOS Device, choose your iPhone. Do not choose a simulator if you want it on the phone.
3. Press the Run button (the triangle), or press Command-R.
4. The first build copies the website into the app. Wait until the phone launches it.
5. If the iPhone says the developer is not trusted, tap Cancel on that alert. Then open Settings, then General, then VPN & Device Management (on some iOS versions it is called Device Management). Tap the Apple ID you used in Xcode, then Trust.
6. Open Comic Writing Room on the phone again.

The room starts empty. That is the real empty state. There is no sample story in the app.

## Keep writing on the phone

What you type is stored in the app, on that iPhone, and it is still there the next time you open the app.

A free Apple ID signature expires after about 7 days. The app will refuse to open until you plug the phone in and press Run again. Keep an Export JSON file so you have a copy that does not depend on that signature.

Deleting the app deletes the writing stored inside it.

## Move writing from Safari or the home-screen icon

1. On the iPhone, open the GitHub Pages site in Safari, or open the existing home-screen icon: https://yair1760-creator.github.io/Comic-writing-room/
2. Tap **Export JSON**.
3. Save that file in the Files app (On My iPhone, or iCloud Drive).
4. Open the new Comic Writing Room app. It is empty until you import.
5. Tap **Import**.
6. Choose the JSON file you just saved.
7. Tap **Replace** when the room asks.
8. Leave the app and open it again. The writing should still be there.

Export JSON in the app opens the iPhone share sheet, which includes Save to Files. Import uses the Files picker. The file is the same JSON the website writes.

On the Mac, choose **My Mac** as the destination and press Run. Export JSON opens a save panel. Import opens a file panel.

## When the website changes

Press Run again. Xcode runs `scripts/sync-web.sh` and copies `index.html`, `manifest.webmanifest`, `sw.js`, and `icons/` into the app. You do not copy those files by hand.

To preview the copy without Xcode, from the repo folder run:

```sh
apple/scripts/sync-web.sh
```

That writes `apple/build/Web`. The website at the repo root is not modified.

Keep this Xcode project inside the `apple` folder. The script looks one level up for the website.

## What to check the first time Xcode builds

- Signing team is your Apple ID, and the bundle id is `com.yairhefetz.comicwritingroom` (or the suffix you had to add).
- Signing & Capabilities does not list iCloud.
- The destination is your iPhone, or My Mac.
- The build log has a step named **Sync Web App**. If the app says the writing room files are missing, that step did not run. Build again from this repo, not from a copied `.xcodeproj` sitting somewhere else.
- The icon is a cream moon inside an ember panel frame, with no lettering. Vector sources are `icons/AppIcon.svg`, `icons/AppIcon-dark.svg`, and `icons/AppIcon-tinted.svg`. The finished PNGs live in `ComicWritingRoom/Assets.xcassets/AppIcon.appiconset`. Every file in that folder is named in `Contents.json`. Do not drop an extra PNG in there, and do not put story text on the icon.
- The first launch shows three short screens. Skip, or Get Started on the last one, and they stay dismissed. That flag is its own browser setting, not part of the comic file, so Export JSON is unchanged.
- Quit and reopen the app once, with something typed or imported, and confirm it is still there.
- In Xcode you can run the **ComicWritingRoomTests** scheme test action (Command-U) after the team is set. Those tests cover the file bridge and the storage rules. They do not contain a story.

## Later, when the paid developer account is approved

1. In Signing & Capabilities, switch Team to the paid team.
2. Use Product, then Archive, to upload to App Store Connect.
3. Only then add iCloud. The place to do that is `ComicWritingRoom/Logic/WritingSyncStore.swift`. Add the capability in Xcode at the same time. Do not add it before the paid account can sign it.

## If something fails

- **No signing team:** add the Apple ID under Xcode Settings, Accounts, then pick it on the ComicWritingRoom target.
- **Developer Mode missing:** plug in the phone, press Run once, then look again under Settings, Privacy & Security.
- **Untrusted developer:** Settings, General, VPN & Device Management, Trust.
- **Blank screen or "files are not in the app bundle":** look in the build log for Sync Web App. The project has to stay at `apple/ComicWritingRoom.xcodeproj` inside this repo.
- **Build error about iCloud or CloudKit:** remove that capability. It should not be there.
- **The phone app will not open after a week:** plug it in and press Run again. Your writing usually stays put, but keep an Export JSON file anyway.
