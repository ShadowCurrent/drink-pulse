# 0060 — Lock Screen widget

**Status**: in-progress  
**Size**: small  
**Created**: 2027-01-02  
**Frozen**: 2027-01-02

## Summary

The Today widget also comes in the two Lock Screen sizes, circular and rectangular. Its amounts are hidden until the person turns on "Show Amounts on Lock Screen" in Settings, and iOS can hide them while the iPhone is locked.

## Context

The owner asked whether an app can switch Lock Screen widgets on and off. No API for that was found in iOS 27, so the app decides what the widget contains (owner, 2027-01-02).

## Scope

**In:** two sizes of Today, the setting, `privacySensitive`.
**Out:** the inline size, Drinks by Day on the Lock Screen, hiding amounts in Today View or StandBy, any change of the protection classes.

## Steps

1. `WidgetSummary.showsLockScreenAmounts` (optional, so that an old file stays readable). `WidgetSummaryService` fills it from the defaults, `WidgetSummaryRefresh` reacts to a change.
2. `WidgetEntryPlan(isOnLockScreen:)`: without the setting one entry, Add Drink, without amounts.
3. `LockScreenView`, and the Widgets section in Settings.
4. Unit tests for 1 and 2, a UI test for the switch, a look at all states, ADR 0027, living docs.

## Done when

The tests of the area pass, and the owner saw both states on a locked iPhone.
