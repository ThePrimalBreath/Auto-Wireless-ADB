# Changelog

All notable changes to this project are listed here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.2] - 2026-12-24

First public release.

### Added

- Turns wireless debugging on when the phone joins a Wi-Fi access point you have already allowed.
- `watch.sh --check` shows what the module would do, without changing anything.
- Update checks through `updateJson`.

### Fixed since the private 1.1 build

- A network with a specially made name can no longer pass as one you allowed.
- Switching wireless debugging off by hand sticks when a hotspot stops or the network listener restarts.
- Tries again when Wi-Fi is slow to get an address.
- Follows the phone more reliably between two allowed access points.
- Only one watcher runs at a time.
- Refuses to install on Android 10 and older, which have no wireless debugging.

### Known limits

- Tested with a simulated phone on a computer, not on every phone and root manager.
- A manual switch-off lasts until the phone disconnects or changes access point.

[1.2]: https://github.com/ThePrimalBreath/Auto-Wireless-ADB/releases/tag/v1.2
