# EntSign

Small on-device IPA signer for **paid Apple Developer / Enterprise** identities:
pick a `.p12`, a `.mobileprovision`, type the p12 password, pick an `.ipa`, tap **Sign**.
No Apple ID, no App Store Connect API key, no network calls.

Signing is done by [zsign](https://github.com/zhlynn/zsign) (MIT, see `Sources/CZsign/LICENSE-zsign.txt`),
vendored at commit `9299685bab7ef99827e06e5dfda93af747386590` with three edits:
`main` renamed to `zsign_cli_main`, the `fork()`-based `ideviceinstaller` helper in `zsign.cpp` stubbed out,
and a debug-only `popen("csreq")` block in `signing.cpp` disabled (`fork`/`popen` are unavailable on iOS). `zsign_bridge.cpp` wraps it for Swift and captures its log.

This is **not** Blitz's code. It is a fresh app around the same signing engine.
It signs and exports the IPA only; it does not install it over the air.

## Build

You need a Mac (or the GitHub Actions workflow in `.github/workflows/build.yml`, which does this for you).

    ./Scripts/build_openssl.sh     # static OpenSSL 3.0.15 for iOS arm64 -> Vendor/openssl
    brew install xcodegen
    xcodegen generate
    xcodebuild -project EntSign.xcodeproj -scheme EntSign -configuration Release \
      -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build \
      CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
    mkdir Payload && cp -R build/Build/Products/Release-iphoneos/EntSign.app Payload/ && zip -qry EntSign-unsigned.ipa Payload

The result is **unsigned**. Sign it once with your own identity (zsign CLI, Blitz, etc.) and install it.

## Use

1. Import the `.p12` and the `.mobileprovision`, enter the p12 password.
2. Choose the IPA. Optionally set a new bundle ID (must fit the profile's App ID).
3. Sign. Share the result or grab it in Files → On My iPhone → EntSign → Signed.
