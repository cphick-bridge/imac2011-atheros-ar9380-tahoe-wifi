# Atheros AR9380 Wi-Fi: 0 networks on macOS Tahoe 26.7.4 with OCLP 3.0.0 (iMac12,2, Mid-2011) - diagnostic data

**Keywords:** OpenCore Legacy Patcher, OCLP, macOS Tahoe 26, Atheros AR9380, AR93xx, `pci168c,30`, AirPortAtheros40, IO80211ElCap, Legacy Wireless, Legacy Wireless Extended, airportd, CoreWiFi, CoreWLAN, iMac 27-inch Mid 2011, iMac12,2, Wi-Fi shows no networks, empty country code.

## Summary

On an iMac12,2 with the built-in Atheros AR9380, the Wi-Fi interface `en1` exists and the kernel driver is loaded and active, but a scan returns **0 networks** and the country code is empty. This is the same picture reported by other owners of Mid-2011 iMacs on Tahoe (links below). This repository collects measured data from one machine, so that someone who knows the Wi-Fi stack can see where the scan path breaks. **There is no fix here.** Nothing in this repository claims a cause.

State on 2026-12-17: macOS 26.7.4 (25G429), OCLP 3.0.0, patch run completed at 00:27 the same day after the 26.7.4 update, all patch sets applied without errors.

## System

| | |
|---|---|
| Model | iMac12,2 (27-inch, Mid 2011) |
| CPU / RAM | Intel Core i7-2600 @ 3.40 GHz, 24 GiB |
| GPU | AMD Radeon HD 6970M |
| Wi-Fi card | Atheros AR9380, PCI `168c:0030` (`IONameMatched = pci168c,30`) |
| macOS | 26.7.4 (25G429), updated over the air from 26.7.3 |
| OCLP | 3.0.0, root patches applied via `--patch_sys_vol` |
| OpenCore | REL-106-2025-11-03 |
| boot-args | `keepsyms=1 debug=0x100 -lilubetaall -btlfxallowanyaddr ipc_control_port_options=0 -nokcmismatchpanic` |
| SIP | custom configuration, `csr-active-config = 0x803`, Kext Signing and Filesystem Protections disabled |
| Network | wired Ethernet in use; Wi-Fi is not connected |

## What works and what does not

- **Kernel driver: looks healthy.** `kmutil showloaded` lists `com.apple.iokit.IO80211ElCap (1110.26)` and `com.apple.driver.AirPort.Atheros40 (700.74.5)`. In the I/O Registry the class `AirPort_AtherosNewma40` is `registered, matched, active`, `IOLinkStatus = 1`, `IO80211DriverVersion = "Atheros 9380: 4.0.74.0-P2P"`, `IO80211Locale = "ETSI"`, channel 1 / 2412 MHz / 20 MHz.
- **Interface:** `en1` is `UP`, `status: inactive`. `networksetup -getairportpower en1` reports `On`.
- **Country code is empty:** `IO80211CountryCode = ""`, and CoreWLAN returns an empty `countryCode()`.
- **Scan returns nothing:** `CWInterface.scanForNetworks(withSSID: nil)` returns 0 networks without throwing an error (`scripts/scan.swift`).
- **The scan leaves no trace.** In the unified log, a scan request produces no line from `airportd`, `wifid` or the kernel at all (`data/scan-and-log.txt`).
- **One recurring error:** Control Center asks `airportd` every two seconds for the interface name (`[GET INTF NAME]`) and the answer is always `err=6` (`ENXIO`, "Device not configured"). See `data/scan-and-log.txt`. A direct CoreWLAN call from a command line tool does find `en1` (`iface: en1`).

## Without the OCLP patches (same machine, same day, 26.7.4)

After the update and before the patch run (measured at 00:23): the two kernel drivers above were loaded and `en1` was `inactive`, but CoreWLAN returned **no interface** (`iface: nil`) and `networksetup -getairportpower en1` printed `Off (forced)`. With the patches the interface appears, but scans stay empty.

## Which files the Wi-Fi patch sets replace

From the marker file `/System/Library/CoreServices/OpenCore-Legacy-Patcher.plist` (full excerpt in `data/system-state.txt`):

| Patch set | Target | Version |
|---|---|---|
| Legacy Wireless | `/usr/libexec/airportd` (overwrite) | 11.7.10-Sandbox (Big Sur) |
| Legacy Wireless | `/System/Library/CoreServices/WiFiAgent.app` (overwrite) | 11.7.10 |
| Legacy Wireless Extended | `CoreWLAN.framework` (merge) | 12.7.2-25 (Monterey) |
| Legacy Wireless Extended | `IO80211.framework`, `WiFiPeerToPeer.framework`, `CoreWiFi.framework` (merge) | 12.7.2-25 |
| Legacy Wireless Extended | `/usr/libexec/wps`, `/usr/libexec/wifip2pd` (overwrite) | 12.7.2 |

The unified log shows `airportd` loading `CoreWiFiOld.dylib` (`_getIfListCopy ... Added 'IFM_IEEE80211' supported interface`, interface count 2).

**Observation, not a diagnosis:** the user-space Wi-Fi stack on this machine is a mix of Big Sur (`airportd`, `WiFiAgent`) and Monterey (frameworks, `wps`, `wifip2pd`) binaries running under a Tahoe 26.7.4 system whose own Control Center is talking to it over `com.apple.private.corewifi-xpc`. I do not know whether that mismatch is related to the empty scan result.

## What has been tried

- Re-applied all OCLP root patches after the 26.7.4 update (this repository's state).
- Others report on an iMac12,2 with the same chip (MacRumors, 17 Nov 2026): device-ID and IOName spoofing, loading `AirPortAtheros40` from `IO80211ElCap` on Tahoe, injecting the patched High Sierra kexts (the last one makes the system not boot) - none worked. On this machine, `AirPortAtheros40` is already loaded from the OpenCore EFI.
- A USB Wi-Fi adapter connected on another Mid-2011 iMac in a report from 13 Dec 2026 (model not stated).

## Reproduce / collect the same data

```sh
swiftc scripts/scan.swift -o scan && ./scan      # one scan through CoreWLAN
zsh scripts/collect.sh > system-state.txt        # read-only, no sudo, MAC address removed
/usr/bin/log show --last 30s --style compact | grep -E "airportd|corewifi"
```

(Use `/usr/bin/log`; in zsh a bare `log` is a different builtin.)

## Open questions

1. Where does `scanForNetworks` stop on this stack, and why does it log nothing?
2. Is the `err=6` answer to `GET INTF NAME` a symptom or a side effect?
3. Does the empty country code matter for the scan, or only for the channel list?
4. Is a newer set of patched Atheros user-space binaries needed for Tahoe, as it was for the move from Big Sur to Monterey?

Measurements from other machines (especially other AR93xx / AR928x iMacs and MacBooks) are welcome as issues.

## Related

- OCLP tracking issue for Tahoe, "General patches needing updates: Wireless": https://github.com/dortania/OpenCore-Legacy-Patcher/issues/1167
- MacRumors, "macOS Tahoe 26 on Unsupported Macs Discussion", page 123 (iMac12,2, post #3,058) and page 131 (Mid-2011 iMac, AR9380, Tahoe 26.7.3, USB adapter connects, built-in card finds nothing): https://forums.macrumors.com/threads/macos-tahoe-26-on-unsupported-macs-discussion.2458481/
- Patched Atheros kext notes (pci168c,30 = AR93xx): https://github.com/khronokernel/IO80211-Patches
