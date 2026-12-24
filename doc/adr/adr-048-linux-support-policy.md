# ADR-048: Support Ubuntu LTS

## Status

Accepted

## Context

[ADR-002](./adr-002-native-backend-and-target-platforms.md) names Linux as a platform but not which systems, and the README did not say either.

A Linux binary starts only where glibc has the functions it was linked against, and building on a newer system can raise that requirement.
One of the two Linux build runners was a label that moves to a newer Ubuntu by itself, so an older system could stop working without a change in this repository.

## Alternatives Considered

### Option 1: State the oldest supported glibc version

#### Pros

- It covers every distribution with one number.

#### Cons

- A user has to look up the glibc version of their system.
- Distributions add functions of later versions to an older glibc, so the number does not say exactly what a system can run.

### Option 2: Support every distribution its vendor maintains

#### Pros

- Nobody on a maintained system is left out.

#### Cons

- Every distribution has its own end date, and RHEL 8 is maintained with a glibc too old for the binaries.

### Option 3: Link statically against musl

#### Pros

- The binary would not depend on glibc at all.

#### Cons

- OpenSSL and libsecret are loaded from the system at run time, which a static binary cannot do reliably.

### Option 4: Support Ubuntu LTS (chosen)

#### Pros

- A user knows the answer from the name of their system, and CI can build and start the binary on it.

#### Cons

- Users of other distributions get no promise.

## Decision

We will support the Ubuntu LTS releases on x86_64 and arm64 for as long as Canonical gives them standard support.

### 1. The binaries are built on the oldest supported release

#### Rationale

A binary built there needs nothing newer than that release has, and starting it there tries it on a system that users have.

### 2. A release leaves the range when its standard support ends

That is a breaking change, so it is released as a new major version.

#### Rationale

The binary may stop working on it from then on, and an automatic update within a major version should never lead there.

### 3. Any other distribution may work, but is not supported

#### Rationale

A distribution whose glibc is as new as that of the oldest supported Ubuntu can usually run the same binary, but nobody here tries it.

### 4. Support is best effort

We keep the binary able to run on the supported releases and look into reports from them, but promise neither a fix nor a date for one.

#### Rationale

CI starts the binary on a single Ubuntu release, so a stronger promise would cover systems that nobody here tries.

### Not Decided Here

- Whether to build in an older environment for RHEL 8 and systems like it: decided when someone who needs it asks.

## Consequences

### Positive

1. **A user can tell at a glance whether they are covered.**
2. **A new Ubuntu runner cannot cut off an older system unnoticed.**

### Negative

1. **Debian, RHEL, and other distributions are not supported**, although the binary starts on several of them.
2. **GitHub may retire the runner before the release leaves the range.**
3. **CI does not show that OpenSSL is found**, because that happens only at the first request.
4. **A problem on a supported release may stay unfixed.**

### Mitigations

- Nothing stops the binary from starting on another distribution, and where glibc is too old the loader names the missing version.
- The binary can be built in a container of the release when its runner is gone.
- The error names the library when OpenSSL cannot be loaded.
- The README says that support is best effort, so nobody relies on a promise that was not made.

## References

- [ADR-002](./adr-002-native-backend-and-target-platforms.md) — the platforms redmoon is built for and how it loads platform libraries.
- [ADR-042](./adr-042-design-evolution-from-adr-027.md) — why the Linux binaries link against the system glibc.
- [endoflife.date: Ubuntu](https://endoflife.date/ubuntu) — when standard support ends for each release.
- [GitHub runner images](https://github.com/actions/runner-images) — how long an Ubuntu image is kept.
