# SideStore 0.7.0 • authentication patch review

Unofficial December 30, 2026 snapshot for independent review. No binary is distributed here. The historical IPA contains personal build paths. Its origin has only been partially verified.

## Review the changes

Start with [SideStore changes](review/SideStore-Changes.patch) and [SideSign changes](review/SideSign-Changes.patch). The modifications cover stored identity consistency checks, remote v3 provisioning and header selection, and sign-in request construction. The SideSign patch also adds request tests. Changes to Apple authentication and the remote service deserve independent review before entering account details.

The source lives in [src](src). The two local dependencies are included directly. Do not update submodules or replace SideSign with the parent project's default revision. Upstream workflows under src are preserved as reference material and do not run from this repository root.

## Verify independently

Run from a clean checkout on macOS or Linux with Bash, Python 3, patch, curl and tar.

    bash review/reconstruct.sh

This downloads three public archives, applies the two patches and compares contents, executable bits and symlink targets against src. Use a fresh checkout for each run. See [verification and build notes](review/VERIFICATION.md) for evidence and limits.

## Testing scope

One iPad user reported successful login, SideStore self-refresh, app installation and app refresh. Those results cover the combined setup. They do not isolate the patch from manual client settings, server choice or session state. WireGuard needs independent testing.

For a reviewed build, record the device model, OS, build hash, installation method, VPN and fresh or existing install. Separate errors before receiving a verification code from errors after submitting it. Disconnect USB and test self-refresh and a separate app refresh over Wi-Fi. Record the new expiry dates and repeat before expiry.

Never submit account names, verification codes, raw logs, headers, pairing files or identity data. Report sensitive findings privately to the maintainer.

## Attribution

Based on [SideStore](https://github.com/SideStore/SideStore), [SideSign](https://github.com/SideStore/SideSign) and [minimuxer](https://github.com/SideStore/minimuxer). See [AGPL-3.0](LICENSE) and included dependency notices. This fork is independent of the upstream maintainers.
