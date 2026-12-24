# ADR-047: Support the Three Newest macOS Releases

## Status

Accepted

## Context

[ADR-002](./adr-002-native-backend-and-target-platforms.md) names macOS as a platform but not which releases of it, so the oldest macOS that runs redmoon was whatever the build runner happened to be.

That is not only a matter of a version number in the binary.
Built on macOS 26 without a deployment target, redmoon links `posix_spawn_file_actions_addchdir`, which first appears in macOS 26.
A program that links a function the OS lacks is stopped at launch with `Symbol not found`, even if it never calls the function, so moving the runner to macOS 26 would have cut off macOS 15 users without anyone deciding to.
Staying on an old runner is no way out, because GitHub keeps only the two newest macOS images.

Apple announces no end-of-life dates.
In practice it ships regular security updates for the three newest major releases, and an older one may still get an occasional update.

## Alternatives Considered

### Option 1: Support whatever the build runner produces

#### Pros

- Nothing to maintain.

#### Cons

- The range changes when the runner does, and users learn of it when the binary does not start.

### Option 2: Support the newest release only

#### Pros

- One release to think about.

#### Cons

- It drops releases Apple still patches, although supporting them costs one build setting.

### Option 3: Support every release that still receives an update

#### Pros

- It reaches the most users.

#### Cons

- An occasional update to an old release would bring it back into support, so nobody could tell the range in advance.

### Option 4: Support the three newest major releases (chosen)

#### Pros

- Anyone can work out the range by counting, and it matches what Apple patches and what Homebrew supports.

#### Cons

- A release that Apple patches for longer than usual is dropped before its last update.

## Decision

We will support the three newest major releases of macOS on Apple silicon.

### 1. The oldest supported release is stated to the build

The build targets the oldest supported release explicitly, whatever macOS it runs on.

#### Rationale

The runner and the supported range change for different reasons, so neither should move the other.

### 2. The range moves with the first redmoon release after a new macOS

When Apple releases a new major version, the next redmoon release drops the oldest one.
That is a breaking change, so it is released as a new major version and named in the release notes.

#### Rationale

Apple's yearly release is the only date that is known to everyone, since no end-of-life date is published.
A user on the dropped release can no longer run the new binary, which is as breaking as a change can be, and an automatic update within a major version should never lead there.

### 3. Support is best effort

We keep the binary able to run on the supported systems and look into reports from them, but promise neither a fix nor a date for one.

#### Rationale

CI starts the binary on a single macOS release, so a stronger promise would cover systems that nobody here tries.

### Not Decided Here

Nothing.

## Consequences

### Positive

1. **The build runner can be upgraded freely** without changing who can run redmoon.
2. **A user can tell in advance** when their macOS leaves the range.

### Negative

1. **The range has to be moved by hand every year**, and nothing fails when that is forgotten.
2. **The binary is not run on the oldest supported release in CI**, so a newer function linked without an availability check would go unnoticed.
3. **A user who cannot upgrade macOS stops getting new versions.**
4. **The major version rises about once a year although no tool changed**, so a user on a supported macOS has to read why.
5. **A problem on a supported system may stay unfixed.**

### Mitigations

- The README says that support is best effort, so nobody relies on a promise that was not made.
- A forgotten move only keeps an old release working for longer.
- The compiler picks the functions that the oldest supported release has, because the build targets it.
- The release notes name the dropped system as the breaking change, and drops that fall due together share one major version.
- Earlier redmoon releases stay available for download and keep running on the macOS they supported.

## References

- [ADR-002](./adr-002-native-backend-and-target-platforms.md) — the platforms redmoon is built for.
- [ADR-042](./adr-042-design-evolution-from-adr-027.md) — why Intel macOS is not a target, and how the assets are built.
- [Apple security releases](https://support.apple.com/en-us/100100) — which releases receive updates.
- [Homebrew support tiers](https://docs.brew.sh/Support-Tiers) — the same range, moved at the same time.
- [GitHub runner images](https://github.com/actions/runner-images) — how long a macOS image is kept.
