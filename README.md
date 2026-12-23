<div align="center">

<h1><img src="assets/header.png" alt="Auto Wireless ADB" width="820"></h1>

**Turns wireless debugging back on by itself when your phone joins a Wi-Fi network you trust**

[![Release](https://img.shields.io/github/v/release/ThePrimalBreath/Auto-Wireless-ADB?style=flat-square&labelColor=1f092e&color=3f6e17)](https://github.com/ThePrimalBreath/Auto-Wireless-ADB/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/ThePrimalBreath/Auto-Wireless-ADB/build.yml?style=flat-square&labelColor=1f092e)](https://github.com/ThePrimalBreath/Auto-Wireless-ADB/actions/workflows/build.yml)
[![Downloads](https://img.shields.io/github/downloads/ThePrimalBreath/Auto-Wireless-ADB/total?style=flat-square&labelColor=1f092e&color=3f6e17)](https://github.com/ThePrimalBreath/Auto-Wireless-ADB/releases)
[![License](https://img.shields.io/github/license/ThePrimalBreath/Auto-Wireless-ADB?style=flat-square&labelColor=1f092e&color=3f6e17)](LICENSE)

</div>

Android switches wireless debugging off every time the phone leaves Wi-Fi. This root module switches it on again when you're back on a network you have already allowed, and leaves every other network alone.

> [!CAUTION]
> While wireless debugging is on, other devices on the same Wi-Fi can reach your phone's debugging port. They still need a computer you have paired before. Only allow networks you trust.

## Features

- **Only your networks:** uses Android's own "Always allow on this network" list. There is nothing else to set up.
- **Respects your choice:** if you switch wireless debugging off by hand, it stays off until the phone disconnects or moves to another access point.
- **Light on battery:** sleeps until Android reports a network change, instead of checking on a timer.
- **Private log:** records what it did, never network names or addresses.

## Install

You need Android 11 or newer and KernelSU, Magisk or APatch.

1. Download `auto-wireless-adb-v1.2.zip` from [Releases](https://github.com/ThePrimalBreath/Auto-Wireless-ADB/releases/latest).
2. Flash it in your root manager and reboot.
3. On each Wi-Fi network you want to use, open **Developer options > Wireless debugging**, turn it on once and tick **Always allow on this network**.

Root managers that support `updateJson` offer new versions automatically.

## Usage

There is nothing to open. Leave Wi-Fi, come back, and about ten seconds later wireless debugging is on.

To see what the module would do right now, without changing anything:

```sh
su -c "sh /data/adb/modules/wifi_adb_auto/watch.sh --check"
```

Its log is `watch.log` in the same folder. To stop it, turn the module off in your root manager.

## Limitations

- Tested on a computer with a simulated phone. Phones differ, so reports from yours are welcome.
- A network is recognised by its access point's address, the same way Android does it. That address can be copied, so a fake access point could make the phone switch wireless debugging on. It would still need a paired computer to get in.
- Mesh systems and routers with several bands use several addresses. Allow each one the first time Android asks.
- Switching it off within about three seconds of it coming on may be undone once.
- Developer options must be on.

## Contributing

Bug reports and ideas are welcome through the [issue forms](https://github.com/ThePrimalBreath/Auto-Wireless-ADB/issues/new/choose). Run the tests with `sh tests/run.sh sh`. Changes are listed in the [CHANGELOG](CHANGELOG.md).

## License

Free to use with credit; derivative works must use the same license. [GPL-3.0](LICENSE) © Primal Breath, with an attribution term under section 7(b) set out in [NOTICE.md](NOTICE.md).

<div align="center">
<br>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/divider-dark.png">
  <img src="assets/divider-light.png" alt="" width="420">
</picture>
<br>
<a href="https://github.com/ThePrimalBreath">More from Primal Breath</a>
</div>
