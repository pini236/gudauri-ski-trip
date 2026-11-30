# Shared fixtures

A pure rule's values live in `tools/fixtures/<rule>.json`. Every client's test suite reads that file; nobody keeps its own copy of the numbers.

- **Pattern for a new part:** (1) put the rule's cases in `<rule>.json` with a one-line `note` saying what makes it; (2) the Swift test (`app/ios/Packages/GudiCore/Tests`, repo root through `Repo.root` or `#filePath`) and the Android unit test read it; (3) a rule change goes through the fixture first, then both implementations.
- **Only pure rules.** No code is shared between platforms; each implements the rule and proves it on the same values.
- Tolerances are in the file (`tol`), not in the tests.
- Fixtures that a tool writes (`peak-projection.json` by `tools/build-peak.py`) are never edited by hand.

| File | Rule | Read by |
|---|---|---|
| `peak-projection.json` | painted-mountain projection, visibility, pick cases | `PeakContractTest`, `StageTest` (Android); `PeakContractTests` (iOS) |
| `peak-light.json` | which picture shows, by the sun | `PeakLightTest` (Android); `PeakLightTests` (iOS) |
