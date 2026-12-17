# ADR-0006: Local code signing

Status: accepted (D10)

**Decision.** `scripts/create-signing-identity.sh` (run by the user, never by the agent) creates a self-signed code-signing certificate "FZmac Local Signing" in the login keychain. `build.sh` signs with that identity if `security find-identity -p codesigning` lists it, and falls back to ad-hoc (`-`) with a warning otherwise. The bundle IDs and the install path `~/Applications` are fixed, so the TCC designated requirement (identifier + certificate leaf) stays stable across updates. With ad-hoc signing the Accessibility grant usually has to be re-done after each rebuild. This is documented in INSTALLATION.md.
