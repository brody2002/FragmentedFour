# Shipping 2.0

## Apple configuration

- Keep the existing bundle ID `brody.FragmentedFour`. Check the signing team and that build 200 is above the latest uploaded build for this version.
- Enable Sign in with Apple and iCloud key-value storage for this App ID, refresh provisioning, and confirm the signed app has both entitlements in `Configuration/FragmentedFour.entitlements`.
- In App Store Connect, create one auto-renewable monthly product named Fragment 4 Daily with ID `brody.FragmentedFour.daily.monthly`. Set the intended US price to $3.00 or confirm the nearest available price before release. Configure no trial or introductory offer. Add localizations, availability and review information. The app displays StoreKit’s localized price.
- The shared scheme runs against `FragmentedFourTests/Daily.storekit` locally. Switch the scheme’s StoreKit configuration to None for sandbox testing against the actual product. No purchase is required to play the five campaign packs.
- Verify purchase, cancellation, restore, renewal, refund, launch in airplane mode and expiration on a sandbox device. Check the midnight UTC rollover. Test restoring progress after reinstall and merging offline games across two devices signed into the same accounts.
- Test a signed upgrade from v1 on a disposable installation. The first v2 launch clears legacy game files. Call out the reset in the release notes.
- Check VoiceOver on a device, the largest text sizes, silent mode and Reduce Motion. Confirm the public issue tracker is the desired support channel, review the bundled dictionary for content and redistribution rights, and publish the reviewed privacy and support URLs before submission.
