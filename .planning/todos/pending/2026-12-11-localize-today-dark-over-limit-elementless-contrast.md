---
created: 2026-12-11T17:10:00.000Z
title: Localize and fix the element-less contrast on Today dark over limit (D13-02)
area: ui
severity: minor
files:
  - drinkpulseUITests/Features/Dashboard/DashboardOverLimitAccessibilityAuditUITests.swift
---

## Problem

`DashboardOverLimitAccessibilityAuditUITests.test_home_dark_overLimit_hasNoAuditIssues()` passes only through the
D11-31 opt-in (`ignoreTabBarElementlessContrast`). The ignored issue is `contrast` on `none#type=nil`, and it persists
with the tab bar hidden, so it comes from app content, not the tab bar glass (V5 in
`.planning/phases/13-ui-test-stabilization/13-TRIAGE.md`). Three eliminations in 13-12 did not localize it. The owner
confirmed D13-02 as a known gap at the phase 13 UAT (2026-12-11) and asked for this follow-up.

## Solution

Localize the element (swap one control at a time on Today in dark appearance over the limit, as plan 0048 did for
onboarding), fix its contrast in the product, then remove `ignoreTabBarElementlessContrast` from this method and run
it 3 of 3 in isolation.
