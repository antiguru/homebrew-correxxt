# Homebrew tap for correxxt

[correxxt](https://github.com/antiguru/correxxt) is an interpreter for Open Object Rexx (ooRexx)
programs, written in Rust. This tap installs its release files with [Homebrew](https://brew.sh).

## Install

```sh
brew install antiguru/correxxt/correxxt
```

Use the full name. This is not one of Homebrew's own taps, and the full name tells Homebrew that
you trust this formula. See [Tap Trust](https://docs.brew.sh/Tap-Trust).

Then try it:

```sh
rexx -e "say 2 + 2"
```

`brew upgrade antiguru/correxxt/correxxt` brings a newer release.

## Supported systems

- macOS 15 or newer on Apple silicon
- Linux on x86-64 with glibc 2.39 or newer, such as Ubuntu 24.04 or Debian 13

Homebrew refuses to install the formula anywhere else. The
[user guide](https://github.com/antiguru/correxxt/blob/main/docs/user-guide.md) describes the
build from source.

The formula cannot be installed next to `regina-rexx`, because both have commands named `rexx` and
`rxqueue`.

## Updates

A workflow looks for a new correxxt release once a day and opens a pull request with its version
and checksums. To do the same by hand, run `bash scripts/update-formula.sh vX.Y.Z`.
