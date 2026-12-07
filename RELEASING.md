# Releasing

How to build a signed, notarized `reCamera-<version>.dmg` for direct distribution.
Run all commands from the repository root.

## One-time setup

1. Install a **Developer ID Application** certificate (with its private key) in the login keychain:

   ```bash
   security find-identity -v -p codesigning
   ```

2. Create an app-specific password for your Apple ID at <https://account.apple.com>
   (Sign-In and Security → App-Specific Passwords).

3. Store the notarization credentials in the keychain under the profile `notary`:

   ```bash
   xcrun notarytool store-credentials notary --apple-id <apple-id> --team-id <team-id>
   ```

4. Set your Apple Team ID in `ExportOptions.plist`.

## 1. Bump the version

Edit `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in `project.yml`, regenerate the Xcode project, and commit:

```bash
xcodegen generate
git commit -am "Version <version>"
```

## 2. Set variables

```bash
VERSION=$(sed -n 's/.*MARKETING_VERSION: "\(.*\)"/\1/p' project.yml)
IDENTITY="Developer ID Application: <Your Name> (<team-id>)"
PROFILE=notary
OUT=build/release
echo "$VERSION"
```

## 3. Clean and test

```bash
rm -rf "$OUT"
xcodebuild test -project CamControl.xcodeproj -scheme CamControlTests -destination 'platform=macOS'
```

## 4. Archive and export

```bash
xcodebuild archive -project CamControl.xcodeproj -scheme CamControl \
    -configuration Release -archivePath "$OUT/reCamera.xcarchive"

xcodebuild -exportArchive -archivePath "$OUT/reCamera.xcarchive" \
    -exportPath "$OUT/export" -exportOptionsPlist ExportOptions.plist \
    -allowProvisioningUpdates
```

## 5. Create, sign, and notarize the DMG

```bash
mkdir -p "$OUT/dmg"
cp -R "$OUT/export/reCamera.app" "$OUT/dmg/"
ln -s /Applications "$OUT/dmg/Applications"

hdiutil create -volname "re:Camera" -srcfolder "$OUT/dmg" \
    -ov -format ULFO "$OUT/reCamera-$VERSION.dmg"

codesign --sign "$IDENTITY" --timestamp "$OUT/reCamera-$VERSION.dmg"
xcrun notarytool submit "$OUT/reCamera-$VERSION.dmg" --keychain-profile "$PROFILE" --wait
xcrun stapler staple "$OUT/reCamera-$VERSION.dmg"
```

## 6. Verify and publish

```bash
spctl -a -vv -t open --context context:primary-signature "$OUT/reCamera-$VERSION.dmg"
xcrun stapler validate "$OUT/reCamera-$VERSION.dmg"
git tag "v$VERSION"
git push origin "v$VERSION"
gh release create "v$VERSION" "$OUT/reCamera-$VERSION.dmg" --title "re:Camera $VERSION"
```
