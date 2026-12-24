# Modestty

**Minimal by design. Extensible by composition.**

Modestty is a minimal, extensible terminal emulator written in Zig.

The name is a play on *modesty* and *TTY*. It reflects Modestty's aim to
do its part well and leave room for other tools.

## Philosophy

Modestty aims to provide a small, dependable core that works well on its
own and gives users the freedom to build their own terminal environments.

As their needs change, users should be able to add, replace, or remove
tools for search, automation, and session management without modifying
Modestty itself.

## Design Principles

Five principles guide the development of Modestty.

- **Minimalism** -- Keep the core focused on terminal emulation, with
  accurate rendering, responsive input, and compatibility with terminal
  applications.
- **Composability** -- Make it easy for users to combine Modestty with
  the tools they already use.
- **Extensibility** -- Provide well-defined interfaces so external tools
  can add functionality without depending on the core's internal data
  structures.
- **Transparency** -- Make it possible to trace how input changes the
  terminal's state and how those changes appear on screen.
- **Independence** -- Keep Modestty usable on its own. Running a shell
  or a full-screen editor should require no plugins or helper services.

## What belongs in the core?

When considering a new feature, ask which parts require knowledge of the
terminal's state and which parts users might want to replace.

Consider a long file path that wraps across two rows in the scrollback.
Modestty should make the complete path available to external tools as a
single string. Users can then choose between an exact match and a fuzzy
search without either search algorithm becoming part of the terminal core.

## Development Status

Modestty is in the early stages of development. The principles and example
above describe the intended design.

## License

Modestty is licensed under the [MIT License](LICENSE).
