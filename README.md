# CarPlay Tweaks

Standalone experimental RootHide tweak for iOS 16 CarPlay. No CarPlay26 dependency. Version 1.0.4 is an on-device test build, not a verified release.

The master switch defaults off. Enable in iPhone Settings > CarPlay Tweaks while parked. Disconnect and reconnect or respring after changes. The clock and battery use native view positions rather than fixed coordinates. If the native status item cannot be identified safely, it remains unchanged. The requested scale is limited by available geometry. Test with CarPlay26 both enabled and disabled.

Diagnostics: enable the Diagnostics switch, reconnect, and open the CarPlay home screen. The report is CarPlayTweaks-Status.txt in the CarPlay process caches directory (or temporary directory if caches cannot be written). It lists status-window view classes and geometry, not message content. Use SSH to locate it if necessary.

Build with the GitHub Actions workflow using RootHide Theos and iPhoneOS16.5 SDK. Download the deb from the successful run's CarPlayTweaks-deb artifact. No release has been verified yet.
