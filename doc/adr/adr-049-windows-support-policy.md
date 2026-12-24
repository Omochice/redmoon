# ADR-049: Support Windows 11

## Status

Accepted

## Context

[ADR-002](./adr-002-native-backend-and-target-platforms.md) names Windows as a platform but not which releases, and the README did not say either.
macOS and Linux now have a stated range, in [ADR-047](./adr-047-macos-support-policy.md) and [ADR-048](./adr-048-linux-support-policy.md), so silence about Windows would read as support for all of it.

The binary gives no answer.
It declares the version of Windows Vista as its minimum, which is a default of the linker and not something anyone has tried.

## Alternatives Considered

### Option 1: Support every Windows that Microsoft supports

#### Pros

- Nobody on a maintained system is left out.

#### Cons

- Whether a user is covered depends on their edition and contract.
- Microsoft ends a version of Windows 11 every year, so the range would change every year.

### Option 2: Support Windows 11 as a whole (chosen)

#### Pros

- A user knows the answer without looking up a date.

#### Cons

- Windows Server and the editions of Windows 10 that Microsoft still maintains are left out.

## Decision

We will support Windows 11 on x86_64 for as long as Microsoft supports it.

### 1. Windows 11 counts as one system

The end of a single version, such as 24H2, changes nothing.
The end of Windows 11 as a whole is a breaking change, so it is released as a new major version.

#### Rationale

A user whose version ends only has to update Windows, so a new major version of redmoon would tell them nothing.

### 2. Any other Windows may work, but is not supported

#### Rationale

An MCP client starts redmoon on the user's own machine, and Windows 11 is the current Windows for it.

### 3. Support is best effort

We keep the binary able to run on Windows 11 and look into reports from it, but promise neither a fix nor a date for one.

#### Rationale

No maintainer machine runs Windows, so a stronger promise could not be kept.

### Not Decided Here

- The Windows after Windows 11: decided when Microsoft releases it.
- Windows on Arm: decided when MoonBit has a toolchain for it and someone asks.

## Consequences

### Positive

1. **A Windows user can tell at a glance whether they are covered.**

### Negative

1. **Windows 10 is not supported**, although it is still in use.
2. **Windows 11 is supported without being tested on it**, because CI runs Windows Server.
3. **A problem on Windows 11 may stay unfixed.**

### Mitigations

- Nothing stops the binary from starting on Windows 10, so its users can still try it at their own risk.
- CI starts the binary on Windows Server, so a build that cannot start on any Windows is caught.
- The README says that support is best effort, so nobody relies on a promise that was not made.

## References

- [ADR-002](./adr-002-native-backend-and-target-platforms.md) — the platforms redmoon is built for.
- [ADR-047](./adr-047-macos-support-policy.md) and [ADR-048](./adr-048-linux-support-policy.md) — the same question for the other platforms.
- [endoflife.date: Windows](https://endoflife.date/windows) — when Microsoft ends each version.
