# Changelog

## 1.0.3 — dark mode percentage
- Match white status-bar lettering in dark appearance, with a thin dark contrast outline across all battery states.
- Preserve light-mode percentage rendering, battery colours, clock and positioning.

## 1.0.2 — native percentage tint
- Cut normal battery percentage glyphs through the indicator overlay to reveal the dock material in light and dark mode.
- Retain high-contrast lettering for adaptive charging, low-power and low-battery states.
- No changes to clock, sizes, or positioning.

## 1.0.1 — flicker fix
- Keep suppressed native status views eligible for discovery.
- Prefer an owned transparent rendering mask, preserving native visibility and existing third-party masks.
- Update overlay artwork only on changes; disable implicit animation during refresh.
- Include suppression strategy counts in diagnostics.

## 1.0.0 — initial test build
- Independent battery and clock preferences.
- Experimental native-view discovery and reversible overlays.
- Adaptive battery colours and CarPlay appearance.
- Diagnostic status hierarchy report, changelog and respring controls.
- RootHide build workflow.
