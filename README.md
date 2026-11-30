# Caffeine Timer

An Omarchy bar widget that keeps the system awake, indefinitely or for a set time. A coffee-cup icon shows the state; the tooltip shows the time left.

![Caffeine Timer: off, on with countdown, and the right-click timer menu](preview.png)

## Install

```bash
omarchy plugin add https://github.com/sjprateek/omarchy-caffeine-timer.git --enable
```

## Usage

- Left click: turn stay-awake on (indefinitely) or off.
- Right click: open a menu with 15 minutes, 30 minutes, 1 hour, 2 hours, indefinitely, or off.
- Command line: the scripts live in the plugin's `bin/` directory and can be run by full path:
  `~/.config/omarchy/plugins/io.github.sjprateek.caffeine-timer/bin/caffeinate 30`
  Optionally symlink `bin/caffeinate` and `bin/decaffeinate` into a directory on your `PATH`, then run `caffeinate [minutes]` and `decaffeinate`.

## Configure

```bash
omarchy bar move io.github.sjprateek.caffeine-timer --section right
```

## Remove

```bash
omarchy plugin remove io.github.sjprateek.caffeine-timer
```

Also delete any symlinks you made to the scripts.

## How it works

`caffeinate` calls `omarchy-toggle-idle stay-awake`. With a timer it also writes the deadline (epoch seconds) to `~/.local/state/omarchy/caffeine-until`. The widget watches that file and calls `decaffeinate` when the deadline passes. `decaffeinate` removes the file and calls `omarchy-toggle-idle allow-idle`.

## Dependencies and privileges

- Omarchy with the idle service (`omarchy-toggle-idle`). No other dependencies, no network access, no elevated privileges.
- Runs unsandboxed as your user, like all Omarchy plugins. It writes only `~/.local/state/omarchy/caffeine-until`.

## License

MIT, see `LICENSE`.

Inspired by krongggggg/omarchy-caffeine (MIT).
