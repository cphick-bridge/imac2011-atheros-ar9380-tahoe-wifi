#!/bin/zsh
# Collects the data used in this repository (read-only, no sudo). Strips the MAC address.
sw_vers; sysctl -n hw.model machdep.cpu.brand_string
echo "--- kexts"; kextstat | grep -iE "atheros|IO80211|AirPort"
echo "--- ioreg (Wi-Fi controller)"; ioreg -r -c IO80211Controller -l | grep -vE "ether|MAC|address" | head -60
echo "--- ifconfig en1"; ifconfig en1 | grep -vE "ether"
echo "--- OCLP patch marker"; /usr/libexec/PlistBuddy -c "Print" /System/Library/CoreServices/OpenCore-Legacy-Patcher.plist | grep -iE "OpenCore Legacy Patcher|Time Patched|Wireless|airportd|WiFiAgent|CoreWLAN|IO80211|CoreWiFi|WiFiPeerToPeer|wps|wifip2pd"
echo "--- csr / boot-args"; csrutil status | head -9; nvram -p | grep -E "boot-args|csr-active-config"
