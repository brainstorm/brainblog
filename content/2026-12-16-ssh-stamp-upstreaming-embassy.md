+++
title = "SSH Stamp gives back: four PRs to Embassy"
date = 2026-12-16
description = "Porting SSH Stamp to the WIZnet W6300 ended up fixing and speeding up Embassy's networking and PIO SPI for everyone."

[taxonomies]
tags = ["rust", "embedded", "embassy", "ssh-stamp", "opensource", "networking"]
+++

TL;DR: Porting [SSH Stamp][ssh_stamp] to a wired Ethernet board turned into [four][pr_7818] [pull][pr_7836] [requests][pr_7838] [to Embassy][pr_7839]: **a driver that no longer wedges itself on a corrupt frame, and a W6300 that goes from 3.5 to 9 Mbit/s, with a path to 14.8**.

[SSH Stamp][ssh_stamp] is a Rust SSH-to-{UART, CAN, I2C} bridge, kindly [funded by NLnet][nlnet_ssh_stamp]. It stands on the shoulders of [Embassy][embassy], so when something below us misbehaves, **the right place to fix it is upstream, not in a vendored copy** that only we benefit from (and that slowly rots in our tree).

# Corrupted frames

While [adding the W6300-EVB-Pico2 board][ssh_stamp_w6300], SSH sessions kept dying. The WIZnet driver trusted whatever size a frame header claimed, so one SPI glitch pushed the RX read pointer past the write pointer and from then on **it happily served stale buffer contents as new frames**, until the chip was reset.

[#7818][pr_7818] extends an [earlier underflow fix][pr_5706] and drains the RX buffer on any bogus header, just like Espressif's own WIZnet driver does. Injecting a corrupt header every 50 frames:

|           | ping loss | duplicate replies | max RTT | SSH sessions |
|-----------|-----------|-------------------|---------|--------------|
| before    | 38%       | 345               | 3.5 s   | 1/5          |
| after     | 2%        | 0                 | 1.5 ms  | 5/5          |

The 2% are the injected frames themselves. Merged!

# Why was the bus glitching anyway?

Following [Dirbaio][dirbaio]'s hints, the root cause turned out to be the RP2040/RP2350 PIO SPI program sampling MISO through the input synchroniser. **[One line bypassing it][pr_7836]** lets the bus run at 25 MHz instead of 8 MHz, taking throughput from 3.5 to 9 Mbit/s. Also merged, thanks!

The remaining two are still open:

* [#7838][pr_7838]: single header write, MAC filter back on and 16 KiB socket buffers on the W6300.
* [#7839][pr_7839]: read the MAC address back after writing it, so **a too-fast or broken bus fails loudly at init** instead of silently corrupting traffic later.

| Bus setup | SPI clock | Throughput (1472 B echo) | RTT (56 B ping) |
|---|---:|---:|---:|
| baseline | 8 MHz | 3.5 Mbit/s | 0.95 ms |
| MISO sync bypass | 25 MHz | 9.0 Mbit/s | 0.73 ms |
| + faster PIO bus tweaks and #7838 | 37.5 MHz | **14.8 Mbit/s** | **0.44 ms** |

# Giving back

None of this is SSH Stamp specific: **anyone running a WIZnet chip or PIO SPI on Embassy gets a sturdier link and 2.5x the throughput** for free, with more to come in the next API-breaking release. As soon as the next Embassy release lands I can drop our vendored copy and support the W6300 properly.

[ssh_stamp]: https://github.com/brainstorm/ssh-stamp
[ssh_stamp_w6300]: https://github.com/brainstorm/ssh-stamp/pull/125
[nlnet_ssh_stamp]: https://nlnet.nl/project/SSH-Stamp/
[embassy]: https://embassy.dev
[dirbaio]: https://github.com/Dirbaio
[pr_5706]: https://github.com/embassy-rs/embassy/pull/5706
[pr_7818]: https://github.com/embassy-rs/embassy/pull/7818
[pr_7836]: https://github.com/embassy-rs/embassy/pull/7836
[pr_7838]: https://github.com/embassy-rs/embassy/pull/7838
[pr_7839]: https://github.com/embassy-rs/embassy/pull/7839
