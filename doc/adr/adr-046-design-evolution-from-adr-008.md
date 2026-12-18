# ADR-046: Design Evolution from ADR-008

## Status

Accepted

## Context

[ADR-008](./adr-008-keyring-module-and-credential-cli.md) section 4 decided that the hidden prompt of `login` lives in redmoon, in a `tty` package that turns off echo and falls back to reading stdin.
The rest of ADR-008 stands, and section 4's reason, that a prompt is not part of a credential store, still keeps the prompt out of `omochice/keyring`.

The prompt is now the published package `Omochice/getpass`, which reads a secret with line editing and reports Ctrl-C instead of dying on it.
`login` calls it, and the `tty` package is removed.

This ADR records that change so that the design-evolution record stays visible and a reader of ADR-008 does not look for a `tty` package that no longer exists.

## Design Changes from ADR-008

### 1. The hidden prompt comes from `Omochice/getpass`

#### Original Design (ADR-008)

A `tty` package in `omochice/redmoon` turns off echo with `termios` on macOS and Linux and with `SetConsoleMode` on Windows, and `login` falls back to reading all of stdin when stdin is not a terminal.

#### Revised Design

`login` reads its key with the prompt of `Omochice/getpass`.
On a terminal, each typed character is shown as `*`, and the prompt is written to the terminal itself rather than to stderr.
When stdin is not a terminal, it reads all of stdin and drops one trailing line ending, as the `tty` package did apart from the line ending, which `login` trims anyway.
It supports macOS, Linux, and Windows.

#### Rationale

The `tty` package turned off echo and nothing else, so the screen gave no sign that a pasted key had arrived, a prompt sent to stderr vanished under `2>log`, and an interrupt ended the process before echo was restored.
A prompt that handles all three is not specific to Redmine, so it belongs in a package of its own, where another command-line tool can use it.
Showing `*` tells the user that the paste went in, at the cost of showing the key's length.
The package can also hide the input entirely, so that choice can be reversed without touching the reader.

### 2. Ctrl-C at the prompt exits with status 130 and no message

#### Original Design (ADR-008)

ADR-008 does not say what Ctrl-C does.
The `tty` package left signal generation on, so Ctrl-C killed the process with `SIGINT` before it restored echo.

#### Revised Design

The prompt reads in raw mode and reports the terminal's intr key as a cancellation after it has restored the terminal.
`login` turns that cancellation into an exit with status 130 without printing anything.

#### Rationale

Status 130 is what a shell reports for a command interrupted by Ctrl-C, so scripts and users see the same result as before.
Printing `error: cancelled` would report a deliberate action as a failure.

### Not Decided Here

Nothing.

## Consequences

### Positive

1. **The user sees that the key went in**, and sees the prompt even when stderr is redirected.
2. **The terminal is restored on every path**, including Ctrl-C.
3. **redmoon carries no C stub of its own for the prompt**.

### Negative

1. **The key's length shows on screen** as a row of `*`.
2. **The prompt depends on a module released from another repository**, and a flake build resolves it only from a mooncakes index that already contains the pinned version.

### Mitigations

- Redmine generates every API key with the same length, so the row of `*` tells an onlooker nothing that holds for one key and not another.
- Renovate proposes new versions of `Omochice/getpass` from mooncakes as it does for every registry module in `moon.mod`, and its lock file maintenance moves the mooncakes index in `flake.lock` forward.

## References

- [ADR-008](./adr-008-keyring-module-and-credential-cli.md) — the decision this ADR refines.
- [Omochice/moonmoon](https://github.com/Omochice/moonmoon) — the repository that releases `Omochice/getpass`.
