// Triggers one Wi-Fi scan through CoreWLAN and prints what the OS sees.
// Build/run: swiftc scan.swift -o scan && ./scan
import CoreWLAN
let c = CWWiFiClient.shared()
if let i = c.interface() {
  print("iface:", i.interfaceName ?? "nil", "power:", i.powerOn(), "country:", i.countryCode() ?? "empty", "ssid:", i.ssid() ?? "nil")
  do { let n = try i.scanForNetworks(withSSID: nil); print("networks found:", n.count) }
  catch { print("scan error:", error) }
} else { print("interface: nil") }
