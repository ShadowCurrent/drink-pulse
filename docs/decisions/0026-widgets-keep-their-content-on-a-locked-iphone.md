# 0026 — Widgets keep their content on a locked iPhone

**Status**: Accepted  
**Date**: 2027-01-02  
**Amends**: [ADR-0025](0025-store-in-the-app-group.md), decision 14, and its rejected alternative "Removing the data protection of the extension"

## Context

The extension had the Data Protection entitlement `NSFileProtectionComplete`, so that no amount shows on a locked iPhone. The owner saw a side effect: after every return from the app to the Home Screen the widget
was empty for about half a second. WidgetKit drops protected content as soon as a widget leaves the screen (`timelineArchiveDataProtected`) and loads it again on the return.

The protection covered less than it seemed. A widget on the Home Screen cannot be seen on a locked iPhone, and our widgets have no Lock Screen size. Only somebody who adds one to Today View or StandBy can see it there.

## Decision

1. **The extension has `NSFileProtectionCompleteUntilFirstUserAuthentication`** (owner, 2027-01-02), the default of iOS and the class of the store. Where a person puts a widget decides whether a locked iPhone shows it.
2. **There is no setting for it in the app.** The class is part of the signed build, and no API found in iOS 27 changes it while the app runs.
3. **The placeholder stays** for the time before the first unlock after a restart and for content that the system redacts.
4. **The files keep their classes:** the store as in ADR 0025, and `widget-summary.json` with complete protection.

## Consequences

- No empty widget after a return from the app.
- Amounts can show on a locked iPhone in Today View and StandBy, if somebody puts a widget there.
- According to Apple, the widgets can now also be added to the desktop of a Mac as iPhone widgets.
- WidgetKit cannot read the summary file while the iPhone is locked. If it asks for new content then, a widget in Today View can say "Open DrinkPulse to update" until the next read.

## Alternatives rejected

- **Keep `NSFileProtectionComplete`:** the empty widget after every return.
- **`NSFileProtectionCompleteUnlessOpen`:** measured, the same empty widget.
- **A switch "Show amounts in widgets":** off would hide the amounts on an unlocked iPhone too.
- **A second, private widget in an extension of its own:** two entries in the gallery and a second extension to maintain, for a case that the place of the widget already decides.

## Sources

Apple documentation in Xcode, 2027-01-02: "Creating a widget extension" (hide sensitive content); `placeholder(in:)`; `RedactionReasons.privacy`. Measurements: `docs/plans/0059-store-in-app-group/execution.md`, 2027-01-02.
