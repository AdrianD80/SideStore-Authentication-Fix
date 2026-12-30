# Source and binary evidence

| Component | Upstream revision |
| --- | --- |
| SideStore | a6cb0e7b5cbe8ab5feef2a357dc9a6bdd6ad5aa0 |
| SideSign | 963bb456041407535948aed989185cce8c129073 |
| minimuxer | f7799c48a95a09ec4c94a8df58b0a55e0d8bb2bb |

SideStore originally references SideSign 752d1ef602aa792a432ffa1e71646dc1ecf7363c. The backup uses the revision in the table. Both patches apply cleanly to those recorded bases. All seven patched files match the backup. The remaining upstream source and minimuxer also match. Local signing config (identical to the sample), Finder metadata, a stale Swift backup, generated products, ownership metadata and the raw build log were excluded. The submodule manifest was removed because the dependencies are vendored. The SideBackup.ipa symlink points to a product generated at build time.

Expected Git tree for src: ba016942ec4424d61b7ab92f33300f93a043475c. Check with git rev-parse HEAD:src.

## Original unsigned artifact

SHA-256: 365ad5ad81460d5e8e3c356edd894ca6bf8346df4443d9dcac230717a4ee05fb

    python3 review/check_ipa.py /path/to/original.ipa

The original matches the Chromebook file. Seven patch strings occur in the main executable. The nested SideBackup.ipa is byte-identical to the saved build product. These checks cannot rule out additional code. No signed build attestation connects the main executable to this tree. Both the app and widget include local user paths. Keep the original private.

## Independent macOS build

Use a clean account with a nonpersonal name, Xcode 26.3 build 17C529 and iPhoneOS 26.2 SDK as indicated by the original Info.plist. Inspect build phases and dependencies before running. The original log records an unsigned Release build and local SideSign. The following procedure adds explicit output paths and a test step. It has not been run on macOS in this review.

    cd src
    cp CodeSigning.xcconfig.sample CodeSigning.xcconfig
    swift test --package-path Dependencies/SideSign --filter GrandSlamHeadersTests
    xcodebuild -project AltStore.xcodeproj -scheme SideStore -sdk iphoneos -configuration Release -skipPackageUpdates -jobs 4 CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO DEVELOPMENT_TEAM=XYZ0123456 ORG_IDENTIFIER=com.SideStore -derivedDataPath "$PWD/build/Derived" build

Inspect build/Derived/Build/Products/Release-iphoneos/SideStore.app. Verify the embedded backup, widget, dependencies and privacy before packaging. Record tool versions, resolved dependencies, source commit and new artifact digest. Compare both builds' executables and resources independently. ZIP timestamps, debug paths and build IDs can differ. Investigate discrepancies before claiming equivalence. Prefer publishing a fresh, traceable build from reviewed source.
