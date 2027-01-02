# 0027 — Lock Screen widgets hide amounts until the person allows them

**Status**: Accepted  
**Date**: 2027-01-02  
**Amends**: [ADR-0026](0026-widgets-keep-their-content-on-a-locked-iphone.md), its context ("our widgets have no Lock Screen size") and decision 2 ("no setting")

## Context

The Today widget gets Lock Screen sizes. Everybody who sees the iPhone can read them. No API was found in iOS 27 that lets an app offer or withdraw a Lock Screen widget while it runs, or show its content only after the unlock.

## Decision

1. **"Show Amounts on Lock Screen" in Settings decides what the widget contains.** Off: an Add Drink button, also on an unlocked iPhone. On: the amounts. It applies only to the Lock Screen sizes.
2. **It is off at first.**
3. **Hidden amounts are not given to WidgetKit at all.** The app writes the choice into `widget-summary.json`, and the timeline then has no amount. A file without the choice, or one that cannot be read, hides them.
4. **Shown amounts are `privacySensitive`.** iOS hides them on a locked iPhone if the person turned off the access of Lock Screen widgets in Settings > Face ID & Passcode. The widget then shows the button instead of redacted texts, because redaction would leave the ring.

## Consequences

- A person who wants the amounts only after the unlock needs both settings. The footer in Settings says so.
- The app cannot read or change the setting of iOS.
- Small widgets in StandBy and Today View follow ADR 0026 and not this setting.

## Alternatives rejected

- **A second extension with `NSFileProtectionComplete`:** amounts only after the unlock, without a choice, and a second extension to maintain.
- **Only `privacySensitive`:** the setting of iOS is on by default, so the amounts would show without the person having chosen it.

## Sources

Apple documentation in Xcode, 2027-01-02: "Creating a widget extension" (hide sensitive content); "Creating accessory widgets and watch complications"; `privacySensitive(_:)` and `RedactionReasons.privacy` (iOS 15); `WidgetFamily.accessoryCircular`, `.accessoryRectangular` and `AccessoryWidgetBackground` (iOS 16).
