import XCTest

/// Shared helpers for the per-screen audit tests of Phase 11.
///
/// The all-screens helpers take the audit types from the caller and report every issue as one
/// `XCTFail`. They hold no global allow-list and exclude no type. A finding can pass only through
/// one of two explicit, per-call parameters:
/// - `exemptElementKeys`, for narrow owner decisions on system-owned controls at AX5 (D11-28 Form
///   controls; round 21 bar controls, `AuditBarControls`), which apply to `dynamicType` and
///   `textClipped` findings only;
/// - `ignoreTabBarOccludedContent`, for the owner decision D11-29: `contrast` and `textClipped`
///   findings on app content that lies under the system tab bar (see `AuditTabBarOcclusion`). Each
///   ignored finding is still recorded, as a warning-severity issue with its type, key and frame;
/// - `ignoreTabBarElementlessContrast`, for the owner decision D11-31: a `contrast` issue that carries
///   no element, only while the real tab bar is shown (see `AuditTabBarOcclusion`), recorded the same way;
/// - `exemptChartDayMarkHitRegionsOf`, for the owner decision D11-30: `hitRegion` findings on the
///   labelled day-mark elements of the named chart (see `AuditChartDayMarks`), recorded the same way.
/// - `exemptSystemControl`, for per-screen owner decisions on system-owned controls the app cannot
///   change (plan 0045: History search field, keyboard suggestions, `UICalendarView`, see
///   `HistoryAuditSystemControls`); the closure returns the reason. Each finding is
///   recorded as a warning, and the count is attached to the result, also when it is zero.
extension XCTestCase {

    /// Pins the simulator-global appearance and restores the value read before the change when the
    /// test ends, so a failure cannot leave the simulator dark. The simulator rejects `.unspecified`,
    /// so a restore of that value becomes `.light`.
    @MainActor
    func pinAppearance(_ appearance: XCUIDevice.Appearance) {
        let previous = XCUIDevice.shared.appearance
        let restored: XCUIDevice.Appearance = previous == .unspecified ? .light : previous
        addTeardownBlock {
            await MainActor.run { XCUIDevice.shared.appearance = restored }
        }
        XCUIDevice.shared.appearance = appearance
    }

    /// Audits the visible viewport once and fails once per reported issue.
    @MainActor
    func assertNoAuditIssues(
        in app: XCUIApplication,
        types: XCUIAccessibilityAuditType,
        screen: String,
        variant: String,
        exemptElementKeys: Set<String> = [],
        ignoreTabBarOccludedContent: Bool = false,
        ignoreTabBarElementlessContrast: Bool = false,
        exemptChartDayMarkHitRegionsOf chartLabel: String? = nil,
        exemptSystemControl: ((XCUIAccessibilityAuditIssue) -> String?)? = nil,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let wantsTabBar = ignoreTabBarOccludedContent || ignoreTabBarElementlessContrast
        let occlusion = wantsTabBar ? try AuditTabBarOcclusion.current(in: app) : nil
        let dayMarks = chartLabel.flatMap { AuditChartDayMarks.current(chartLabel: $0, in: app) }
        var exempted = 0
        var ignored = 0
        var dayMarkIgnored = 0
        var elementlessIgnored = 0
        var systemControlIgnored = 0
        try app.performAccessibilityAudit(for: types) { issue in
            if Self.isExempt(issue, elementKeys: exemptElementKeys) {
                exempted += 1
            } else if let reason = exemptSystemControl?(issue) {
                // Owner decision per screen (e.g. plan 0045 History system controls); recorded and counted.
                systemControlIgnored += 1
                self.recordAuditWarning("Exempted system-control audit issue (\(reason)): screen=\(screen) "
                    + "variant=\(variant) type=\(AccessibilityAuditKey.typeName(for: issue.auditType)) "
                    + "element=\(AccessibilityAuditKey.elementKey(for: issue.element))", file: file, line: line)
            } else if let dayMarks, let frame = dayMarks.exemptFrame(for: issue) {
                dayMarkIgnored += 1
                self.recordExemptedDayMarkIssue(issue, frame: frame, screen: screen, variant: variant,
                                                file: file, line: line)
            } else if ignoreTabBarElementlessContrast, let occlusion, occlusion.isElementlessContrast(issue) {
                elementlessIgnored += 1
                self.recordElementlessContrastIssue(issue, tabBarFrame: occlusion.tabBarFrame, screen: screen,
                                                    variant: variant, file: file, line: line)
            } else if ignoreTabBarOccludedContent, let occlusion, let frame = occlusion.occludedFrame(for: issue) {
                ignored += 1
                self.recordIgnoredIssue(issue, frame: frame, tabBarFrame: occlusion.tabBarFrame,
                                        screen: screen, variant: variant, file: file, line: line)
            } else {
                Self.recordAuditIssue(issue, screen: screen, variant: variant, file: file, line: line)
            }
            // true means handled, so the system records no second failure.
            return true
        }
        if exempted > 0 {
            let note = XCTAttachment(string: "Exempted (owner AX5 exemption: D11-28 Form controls / round 21 bar controls) "
                + "audit reports: \(exempted); "
                + "screen=\(screen) variant=\(variant) keys=\(exemptElementKeys.sorted())")
            note.lifetime = .keepAlways
            add(note)
        }
        if exemptSystemControl != nil {
            let note = XCTAttachment(string: "Exempted system-control audit reports: \(systemControlIgnored); "
                + "screen=\(screen) variant=\(variant)")
            note.lifetime = .keepAlways
            add(note)
        }
        if ignoreTabBarOccludedContent {
            recordIgnoredCount(ignored, tabBarFound: occlusion != nil, screen: screen, variant: variant,
                               file: file, line: line)
        }
        if ignoreTabBarElementlessContrast {
            recordElementlessContrastCount(elementlessIgnored, tabBarFound: occlusion != nil, screen: screen,
                                           variant: variant, file: file, line: line)
        }
        if chartLabel != nil {
            recordExemptedDayMarkCount(dayMarkIgnored, chartFound: dayMarks != nil, screen: screen,
                                       variant: variant, file: file, line: line)
        }
    }

    @MainActor
    func recordAuditWarning(_ message: String, file: StaticString, line: UInt) {
        let location = XCTSourceCodeLocation(filePath: file, lineNumber: line)
        let warning = XCTIssue(
            type: .assertionFailure,
            compactDescription: message,
            detailedDescription: nil,
            sourceCodeContext: XCTSourceCodeContext(location: location),
            associatedError: nil,
            attachments: [],
            severity: .warning
        )
        record(warning)
    }

    /// True only for a `dynamicType` or `textClipped` issue whose element key is in the explicit
    /// per-call set. Every other issue (and every other type) is a failure.
    @MainActor
    private static func isExempt(_ issue: XCUIAccessibilityAuditIssue, elementKeys: Set<String>) -> Bool {
        guard !elementKeys.isEmpty,
              issue.auditType == .dynamicType || issue.auditType == .textClipped
        else { return false }
        return elementKeys.contains(AccessibilityAuditKey.elementKey(for: issue.element))
    }

    /// Audits the launch viewport, then scrolls up to `maxPages - 1` more times and audits each
    /// new viewport. The page number is appended to the variant text ("ax5 page 2").
    @MainActor
    func assertNoAuditIssuesWhileScrolling(
        in app: XCUIApplication,
        types: XCUIAccessibilityAuditType,
        screen: String,
        variant: String,
        maxPages: Int = 4,
        exemptElementKeys: Set<String> = [],
        ignoreTabBarOccludedContent: Bool = false,
        exemptSystemControl: ((XCUIAccessibilityAuditIssue) -> String?)? = nil,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        for page in 1...max(maxPages, 1) {
            let pageVariant = page == 1 ? variant : "\(variant) page \(page)"
            try assertNoAuditIssues(
                in: app, types: types, screen: screen, variant: pageVariant,
                exemptElementKeys: exemptElementKeys,
                ignoreTabBarOccludedContent: ignoreTabBarOccludedContent,
                exemptSystemControl: exemptSystemControl, file: file, line: line
            )
            guard page < maxPages else { break }
            let scrollable = [app.scrollViews, app.collectionViews, app.tables]
                .map { $0.firstMatch }
                .first { $0.exists }
            guard let scrollable else { break }
            scrollable.swipeUp()
        }
    }

    /// Narrower than `assertNoAuditIssues`: fails on audit findings, of the caller's types, that are
    /// reported for a test-only probe element, and nothing else. Findings on other elements are out of
    /// scope here and stay covered, unfiltered, by the per-screen audit classes. Every identifier in
    /// `requiredIdentifiers` must resolve first, so a missing probe never passes vacuously.
    @MainActor
    func assertNoAuditIssuesOnProbes(
        in app: XCUIApplication,
        types: XCUIAccessibilityAuditType,
        requiredIdentifiers: [String],
        identifierPrefixes: [String],
        screen: String,
        variant: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        for identifier in requiredIdentifiers {
            let found = app.descendants(matching: .any).matching(identifier: identifier).firstMatch.exists
            if !found {
                XCTFail("Probe element missing before audit: screen=\(screen) element=\(identifier)",
                        file: file, line: line)
            }
        }
        try app.performAccessibilityAudit(for: types) { issue in
            let identifier = issue.element?.identifier ?? ""
            if identifierPrefixes.contains(where: { identifier.hasPrefix($0) }) {
                Self.recordAuditIssue(issue, screen: screen, variant: variant, file: file, line: line)
            }
            return true
        }
    }

    /// Records one issue under the stable key format.
    @MainActor
    private static func recordAuditIssue(
        _ issue: XCUIAccessibilityAuditIssue,
        screen: String,
        variant: String,
        file: StaticString,
        line: UInt
    ) {
        let typeName = AccessibilityAuditKey.typeName(for: issue.auditType)
        let elementKey = AccessibilityAuditKey.elementKey(for: issue.element)
        XCTFail("Accessibility audit issue: "
                + "screen=\(screen) variant=\(variant) "
                + "type=\(typeName) element=\(elementKey)",
                file: file, line: line)
    }
}
