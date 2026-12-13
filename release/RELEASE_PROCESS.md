# Release preferences

- CurseForge automatic publishing was confirmed working by Derek after the v1.0.4 tag push on November 25, 2026.
- Starting with the next release, use `PaladinTankKit-<version>.zip` as the CurseForge file's displayed name, matching the archive name, rather than displaying only a version tag such as `v1.0.4`.
- Leave the existing 1.0.4 release and tag unchanged. Check how the configured CurseForge packager derives the displayed name before the next release and apply the naming preference through the appropriate release setting or tag convention.
- Keep the TOC version, release notes, archive version and release tag consistent for each new release.
- For 1.0.5, publish the annotated tag `PaladinTankKit-1.0.5.zip` with `release/RELEASE_NOTES.md` as its message. CurseForge displayed the previous tag verbatim; use the archive-style tag name for the requested display name. Do not also push a second 1.0.5 tag, which could create a duplicate release.

- For 1.0.6, use only the annotated tag `PaladinTankKit-1.0.6.zip`, carrying the full `release/RELEASE_NOTES.md` message. This matches the archive-style display convention confirmed for 1.0.5. Do not also publish a v1.0.6 tag.

- For 1.0.7, publish only the annotated tag `PaladinTankKit-1.0.7.zip` using `release/RELEASE_NOTES.md` as its message. Keep the TOC and archive at 1.0.7; do not also push v1.0.7.

- For 1.0.8, use only the annotated tag `PaladinTankKit-1.0.8.zip`, carrying `release/RELEASE_NOTES.md` as its full message. This preserves the established CurseForge archive-style display name. Do not also publish v1.0.8.

- Version 1.1 uses 1.1.0 in the TOC, package metadata and archive. Publish only the annotated tag `PaladinTankKit-1.1.0.zip`, using release/RELEASE_NOTES.md as its message. The matching archive is PaladinTankKit-1.1.0.zip. Do not publish a second version tag.

- For 1.1.1, publish only the annotated tag `PaladinTankKit-1.1.1.zip` with the full release/RELEASE_NOTES.md message and `--cleanup=verbatim` to preserve Markdown headings. TOC, Core, package metadata and archive use 1.1.1. This retains the confirmed CurseForge archive-style naming convention; do not add a v1.1.1 tag.

- For 1.1.2, publish only the annotated tag `PaladinTankKit-1.1.2.zip` with the full release/RELEASE_NOTES.md message and `--cleanup=verbatim`. Core, TOC, package metadata and archive use 1.1.2. Retain the established CurseForge display-name convention; do not add a v1.1.2 tag.

- For 1.2.0, publish only the annotated tag `PaladinTankKit-1.2.0.zip`, with release/RELEASE_NOTES.md verbatim. Core, TOC, package metadata and archive use 1.2.0. Use the established archive-style CurseForge display-name convention; do not add a second version tag. Publication authorized December 12, 2026.

- For 1.2.1, publish only the annotated tag `PaladinTankKit-1.2.1.zip`, with `--cleanup=verbatim` and release/RELEASE_NOTES.md as its message. Core, TOC, package metadata and archive use 1.2.1. Preserve the established CurseForge archive-style display name; do not add a v1.2.1 tag. Publication authorized December 13, 2026.
