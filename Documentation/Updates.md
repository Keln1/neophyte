# Publishing Neophyte updates

Neophyte 1.0 and later use Sparkle and the signed feed at
`Updates/appcast.xml` on this repository's main branch. The signing key
stays in the maintainer's macOS Keychain under
`dev.warframe-mini.launcher.updates`. The app embeds only the public key.
Keep a protected backup of the private key. Never upload it.

1. Increase the display version and build number in
   `BuildScripts/build-mini-launcher.sh`. The build number must always
   increase.
2. Run `BuildScripts/build-mini-launcher.sh`.
3. Upload the resulting DMG to a GitHub Release tagged `vVERSION` with
   the file name `Neophyte-VERSION.dmg`, then publish the release.
4. Sign the release image and its feed from the Mac with the Keychain item:

   ```sh
   BuildScripts/create-appcast.sh .build/mini-launcher/Neophyte.dmg VERSION BUILD_NUMBER
   ```

5. Commit and push `Updates/appcast.xml` after the DMG is publicly
   downloadable. A release upload alone does not update the feed.
6. Confirm the update from an older installed build.

This process updates Neophyte. The official Warframe launcher continues to
manage game content. Users on 0.x install 1.0 manually once.
