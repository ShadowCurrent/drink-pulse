---
phase: quick-261129-ggr
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - drinkpulse/Features/History/Header/HistoryHeaderState.swift
  - drinkpulse/Features/History/Header/HistoryAccessibilityID.swift
  - drinkpulse/Features/History/Header/HistoryNavigation.swift
  - drinkpulse/Features/History/Header/HistoryHeader.swift
  - drinkpulse/Features/History/Header/HistoryHostingController.swift
  - drinkpulse/Features/History/Header/HistoryHostingController+Search.swift
  - drinkpulse/Features/History/Header/HistoryPages.swift
  - drinkpulse/Features/History/Header/HistorySearchResultsPage.swift
  - drinkpulse/Features/History/HistoryView.swift
  - drinkpulse/Features/History/HistoryView+Previews.swift
  - drinkpulse/Features/History/HistorySearchPreviewData.swift
  - drinkpulse/Features/History/HistoryListQueryView.swift
  - drinkpulse/Features/History/Components/HistoryEventRow.swift
  - drinkpulse/Features/History/EditEventView.swift
  - drinkpulse/Features/History/EditEventView+Actions.swift
  - drinkpulse/Features/Shell/RootShellView.swift
  - drinkpulse/Features/Shell/ShellEnvironment+Preview.swift
  - drinkpulseTests/Features/History/Header/HistoryHeaderStateTests.swift
  - docs/decisions/0015-uikit-history-header.md
  - docs/architecture.md
  - README.md
  - .planning/PROJECT.md
  - docs/DEVLOG.md
  - .claude/context/current-focus.md
  - .claude/context/open-questions.md
files_deleted:
  - drinkpulse/Features/History/HistorySearchableList.swift
autonomous: true
requirements:
  - REQ-quick-history-uikit-header
user_setup: []

estimate:
  tokens: 140000
  raw_tokens: 140000
  tasks: 3
  confidence: low

must_haves:
  truths:
    - "Tapping List or Calendar in the History bar swaps the content in the same pass: no delayed task, no picker-owned mirror state remains in History code (the 350 ms swap delay is gone)."
    - "The History bar is owned by UIKit: the root of a UINavigationController is a UIHostingController subclass whose root view is the SwiftUI page; a UISegmentedControl sits in navigationItem.titleView; the system default (soft) scroll edge effect is kept, with no explicit edge-effect style."
    - "On the List segment with at least one event, a native UISearchController with scope bar All / Named / Unnamed is attached; its search results controller covers the page only while the filter (text or a non-All scope) is active; on Calendar or with no events no search UI is attached."
    - "Every History row (list, search results, calendar day) takes one navigation path: a Button that asks the UIKit navigator to push Edit Drink, with a visible tap highlight and a trailing chevron; no env-based NavigationLink or Button fork exists."
    - "Edit Drink pushed through UIKit still works end to end: Back, Save pops, Log Again pops and logs, Delete confirms then pops, the type row pushes the type list and selecting a type returns with the new type shown."
    - "The empty state (NoDrinksYetView) shows on List with no events, dp_logViewLoad('History') fires, and the initial segment can be Calendar (initialSegment)."
    - "ShellEnvironment is passed to the History header directly (no AnyView wrap closure); healthService and the other shell values reach the page, the results page and every pushed page."
    - "Existing History accessibility identifiers are unchanged; the new identifiers history.segment, history.search.bar, history.search.field, history.search.resultsHost and history.list exist and are listed in the SUMMARY for 261129-ggs."
    - "ADR-0015 records the UIKit exception with Apple sources; the open question about the History segment-swap delay is resolved and removed; living docs match the code."
    - "Build has zero warnings, scoped unit and UI runs are green on the iPhone 18 Pro simulator, every Swift file is at most 300 lines, nothing is pushed."
  artifacts:
    - path: drinkpulse/Features/History/Header/HistoryHeaderState.swift
      provides: "Observable, testable state the UIKit bar items write and the SwiftUI pages read: segment, search text, scope, hasEvents, derived filter, showsSearch, showsSearchResults, safe index mapping, availability callback"
    - path: drinkpulse/Features/History/Header/HistoryHostingController.swift
      provides: "UIHostingController subclass: segmented titleView, state wiring, UIKit push and pop"
    - path: drinkpulse/Features/History/Header/HistoryHostingController+Search.swift
      provides: "UISearchController with scope bar and results controller; UISearchResultsUpdating and UISearchBarDelegate"
    - path: drinkpulse/Features/History/Header/HistoryHeader.swift
      provides: "UIViewControllerRepresentable that builds the UINavigationController and applies the ShellEnvironment"
    - path: drinkpulse/Features/History/Header/HistoryNavigation.swift
      provides: "Environment value with push and pop, and the HistoryDestination enum"
    - path: drinkpulseTests/Features/History/Header/HistoryHeaderStateTests.swift
      provides: "Swift Testing coverage of every branch of HistoryHeaderState and a pin of the new accessibility identifiers"
    - path: docs/decisions/0015-uikit-history-header.md
      provides: "ADR for the UIKit History header exception"
  key_links:
    - from: drinkpulse/Features/Shell/RootShellView.swift
      to: drinkpulse/Features/History/Header/HistoryHeader.swift
      via: "the History UIKitTabShell.Page content is HistoryHeader(environment: shellEnvironment)"
    - from: drinkpulse/Features/History/Header/HistoryHostingController.swift
      to: drinkpulse/Features/History/Header/HistoryHeaderState.swift
      via: "the segmented control action calls state.select; availability callback attaches or detaches the search controller"
    - from: drinkpulse/Features/History/Header/HistoryHostingController+Search.swift
      to: drinkpulse/Features/History/Header/HistorySearchResultsPage.swift
      via: "UISearchController(searchResultsController:) hosts the results page; showsSearchResultsController follows state.showsSearchResults"
    - from: drinkpulse/Features/History/Components/HistoryEventRow.swift
      to: drinkpulse/Features/History/Header/HistoryNavigation.swift
      via: "row Button calls the historyNavigation environment push with .editEvent"
    - from: drinkpulse/Features/History/EditEventView+Actions.swift
      to: drinkpulse/Features/History/Header/HistoryNavigation.swift
      via: "Save, Log Again and Delete call the navigation pop; the type row pushes .typeList"
---

<objective>
Productionize the owner-approved prototype (commit df7f932, branch proto/history-uikit-segment, memory history-uikit-header-proto): the History header owned by UIKit, replacing the 350 ms segment-swap delay workaround.

Purpose: a segmented Picker in a SwiftUI toolbar loses its thumb animation when the content swap changes the bar in the same transaction (iOS 27.2, device and simulator). The prototype proved the SwiftUI toolbar bridge is the cause: with the bar items owned by UIKit the swap can be immediate. This plan ports it with what the prototype dropped restored (empty state, view-load log, initial segment, row tap highlight), one navigation path for rows, and an ADR for the exception to the SwiftUI-only stack (like ADR-0014).

Output: a new `Features/History/Header/` folder, a state-driven `HistoryView` page, History rows and Edit Drink navigating through UIKit, ADR-0015, updated living docs, and a SUMMARY that lists the new accessibility identifiers and the History UI tests expected to break (for sibling quick task 261129-ggs).

New accessibility identifiers for sibling task 261129-ggs (also listed in the SUMMARY):
- history.segment: the UISegmentedControl in navigationItem.titleView (accessibility label is the localized history.segment.picker string; its buttons are List and Calendar, found under navigationBars).
- history.search.bar: the UISearchBar. history.search.field: its search text field.
- history.search.resultsHost: the view of the search results controller. history.list: the SwiftUI List of the paginated list.
- Scope bar: UIKit exposes no public view for it, so its buttons are addressed by the app-owned labels All, Named and Unnamed inside segmentedControls (it only exists while search is active; while it shows, segmentedControls.firstMatch may be either control, so address the titleView control by history.segment). Give it an identifier only if public API allows.
- Unchanged: history.search.results, history.calendar, history.dayHeader, history.row.logAgain, history.row.delete, history.calendar.today, addDrink.button; the navigation bars are still found as History and Edit Drink.

History UI tests predicted to break (static read of their queries, not yet run; Task 3 marks each as observed or predicted): HistorySearchUITests and HistorySearchAccessibilityAuditUITests (the search field, Cancel position and scope bar now belong to a UIKit search controller), HistoryAccessibilityAuditUITests and the HistoryAuditSystemControls exemptions (they target the SwiftUI search field), and the HistoryInteractionUITests directional-transition tests only through a stale comment about the removed delay. 261129-ggs rewrites them; this task does not.

Plan:pre hook review: no external API or AI integration; no `@Model` or schema change (CloudKit and HealthKit forward-compat untouched, grams of pure alcohol remain the unit of truth); no singular-to-plural shift. Package installs: none.

Branch: `feature/history-uikit-header` (from main at 1fde94a) is already checked out; no branch task. No worktree: build and test through Xcode MCP on the main checkout. Commit locally per task as `[quick-261129-ggr] ...` with no AI attribution lines (AGENTS.md); never push.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@AGENTS.md
@.planning/STATE.md
@docs/decisions/0014-uikit-tab-bar-outline-icons.md
@docs/architecture.md
@.claude/context/open-questions.md
@drinkpulse/Features/History/HistoryView.swift
@drinkpulse/Features/History/HistorySearchableList.swift
@drinkpulse/Features/History/HistoryListQueryView.swift
@drinkpulse/Features/History/HistorySearchResultsQueryView.swift
@drinkpulse/Features/History/HistorySearchFilter.swift
@drinkpulse/Features/History/Components/HistoryEventRow.swift
@drinkpulse/Features/History/EditEventView.swift
@drinkpulse/Features/History/EditEventView+Actions.swift
@drinkpulse/Features/Shell/RootShellView.swift
@drinkpulse/Features/Shell/ShellEnvironment.swift
@drinkpulse/Features/Shell/UIKitTabShell.swift

Prototype source (read fully, do not copy blindly; it is a reference, not for merge): `git show df7f932` and `git diff main...proto/history-uikit-segment`. The prototype's dead SwiftUI-toolbar control file and its off-by-default flag exist only on the prototype branch; the current branch never had them, so nothing is removed for them, they are simply not ported (verify with grep).

Owner-approved facts from the prototype (memory history-uikit-header-proto, tab-lens-outline-fill):
- Root of the UINavigationController is a UIHostingController subclass whose rootView is the SwiftUI page. A parent container with hand-found scroll views and setContentScrollView gave a wrong gap under the scope bar and no edge in Calendar.
- UISegmentedControl in navigationItem.titleView. A representable control inside a SwiftUI principal toolbar slot still flickered, so the toolbar bridge is the culprit.
- Native UISearchController with scope bar and a results controller; the results controller is shown only while the filter is active.
- Keep the automatic (soft) edge effect; a forced hard style leaves a stuck band on iOS 27.2 (owner rejected).
- A navigation link without a NavigationStack renders dimmed, so rows push through UIKit.

Apple documentation the planner consulted through Xcode MCP DocumentationSearch (the executor must re-consult before writing each call and record the sources and availability in ADR-0015; AGENTS.md forbids guessing):
- UIKit: UISearchController (init(searchResultsController:), searchResultsUpdater, automaticallyShowsSearchResultsController, showsSearchResultsController: visible when the search controller is active, scopeBarActivation with onSearchActivation: shows the scope bar when search becomes active and hides it after cancellation, searchBar). UISearchBar (scopeButtonTitles, selectedScopeButtonIndex; no scope bar when fewer than two titles). UISearchBarDelegate.searchBar(_:selectedScopeButtonIndexDidChange:). UISearchResultsUpdating.updateSearchResults(for:).
- UIKit: UINavigationItem (titleView, searchController, preferredSearchBarPlacement with stacked, hidesSearchBarWhenScrolling false keeps the bar regardless of scroll position). UISegmentedControl init(frame:actions:) and selectedSegmentIndex. UINavigationController pushViewController(_:animated:) and popViewController(animated:) (does nothing on the root). UIAccessibilityIdentification.accessibilityIdentifier. UIViewController setContentScrollView(_:for:) (the rejected container approach). UIScrollEdgeEffect.Style (left at the default).
- SwiftUI: UIHostingController (init(rootView:), rootView). UIViewControllerRepresentable (make called once, update for later changes). EnvironmentValues.dismiss: documented as dismissing a modal presentation or popping a view from a NavigationStack, "no effect on a view that isn't currently presented". It is not documented to pop a UIKit navigation stack, which is why Edit Drink pops through an explicit navigator.
- SwiftUI navigationDestination and NavigationLink are documented for NavigationStack only, so the Edit Drink type list is pushed through the same UIKit navigator.

Existing facts the executor must keep stable:
- Identifiers that stay as they are: history.search.results (SwiftUI results container), history.calendar, history.dayHeader, history.row.logAgain, history.row.delete, history.calendar.today, addDrink.button, editDrink.typeRow, editDrink.logAgain, editDrink.delete, drinkForm.confirm, confirmDeleteButton, confirmContextDeleteButton. The UIKit navigation bar must still be found as navigationBars["History"] (set the controller title to the localized tab.history string) and Edit Drink as navigationBars["Edit Drink"].
- Launch arguments for simulator checks: -dp_onboarding_done YES -dp_uitest YES -dp_uitest_unit metric, plus -dp_uitest_dataset search (Guinness today, Tyskie 200 days ago, an unnamed 330 ml beer today), multiday, or empty.
- Interfaces: ShellEnvironment (modelContext, healthService, firstRunRevealed, addDrink, drinkLogged, and in Debug replayOnboarding) is a ViewModifier; UIKitTabShell.Page(tab:title:symbol:content: AnyView); HistorySearchFilter(text:scope:) with isActive, predicate and emptyState; EditEventDestination(route:); DrinkTypeSelectionView(current:onSelect:); NoDrinksYetView(title:message:systemImage:); AddDrinkToolbarItem; BrandBackdrop; EditEventRoute(uuid:).
- Existing localized keys cover every string (history.segment.picker, history.search.prompt, history.search.scope.*, tab.history, history.emptyTitle, history.emptyDescription); add no new user-facing strings. Every user string goes through String(localized:).
- Living-docs contradiction to surface, not silently fix beyond the current-focus header: .claude/context/current-focus.md says the UIKit tab bar work is on unmerged branch try/uikit-tab-lens, but git history has it on main (eb9142e) and memory says merged. Verify with git branch --contains eb9142e and report it in the SUMMARY; correct only the current-focus status wording.
- AGENTS.md is owner-owned: do not edit it. Owner memory says "no ADRs for the native port"; this task explicitly requests an ADR for the UIKit exception, so the explicit request wins (note it in the ADR and SUMMARY).
</context>

<tasks>

<task type="tracer" tdd="true">
  <name>Task 1: Tracer - List/Calendar swap and row-to-Edit push through the UIKit header</name>
  <files>
    drinkpulseTests/Features/History/Header/HistoryHeaderStateTests.swift,
    drinkpulse/Features/History/Header/HistoryHeaderState.swift,
    drinkpulse/Features/History/Header/HistoryAccessibilityID.swift,
    drinkpulse/Features/History/Header/HistoryNavigation.swift,
    drinkpulse/Features/History/Header/HistoryHeader.swift,
    drinkpulse/Features/History/Header/HistoryHostingController.swift,
    drinkpulse/Features/History/Header/HistoryPages.swift,
    drinkpulse/Features/History/HistoryView.swift,
    drinkpulse/Features/History/HistoryView+Previews.swift,
    drinkpulse/Features/History/HistorySearchPreviewData.swift,
    drinkpulse/Features/History/HistorySearchableList.swift,
    drinkpulse/Features/History/Components/HistoryEventRow.swift,
    drinkpulse/Features/Shell/RootShellView.swift,
    drinkpulse/Features/Shell/ShellEnvironment+Preview.swift
  </files>
  <read_first>
    git show df7f932 (all of it); drinkpulse/Features/History/HistoryView.swift; drinkpulse/Features/History/HistorySearchableList.swift; drinkpulse/Features/History/Components/HistoryEventRow.swift; drinkpulse/Features/History/HistorySearchFilter.swift; drinkpulse/Features/History/HistorySearchScope.swift; drinkpulse/Features/History/HistorySegment.swift; drinkpulse/Features/Shell/RootShellView.swift; drinkpulse/Features/Shell/ShellEnvironment.swift; drinkpulse/Features/Shell/UIKitTabShell.swift; drinkpulse/Features/History/EditEventView.swift lines 90-120 (the existing chevron-row pattern); docs/decisions/0014-uikit-tab-bar-outline-icons.md
  </read_first>
  <behavior>
    HistoryHeaderState (a MainActor, Observable class; Swift Testing, MainActor tests):
    - Fresh state: segment is list, search text empty, scope is all, filter inactive, hasEvents false, showsSearch false, showsSearchResults false, segmentIndex 0, scopeIndex 0.
    - Created with segment calendar: segmentIndex is 1; setHasEvents(true) leaves showsSearch false.
    - showsSearch is true only when segment is list AND hasEvents is true.
    - showsSearchResults is true only when showsSearch AND the filter is active: text "guin" gives true; whitespace-only text gives false (HistorySearchFilter trims); scope named with empty text gives true; scope all with empty text gives false; hasEvents false gives false even with text.
    - select(.calendar) after text "guin" and scope named resets text to empty and scope to all; select(.list) again leaves the search empty. Selecting the already selected segment is a no-op.
    - select(segmentIndex:) maps 0 to list and 1 to calendar; 2 and -1 are ignored (segment unchanged).
    - setScope(index:) maps 1 to named and 2 to unnamed; 3 and -1 are ignored; scopeIndex mirrors the scope.
    - onSearchAvailabilityChange fires exactly once each time showsSearch flips (setHasEvents(true), select(.calendar), select(.list) back); it does not fire for text or scope changes, selecting the same segment, setting the same hasEvents value, or flipping hasEvents while on calendar.
    - resetSearch() clears text and scope to all and does not fire the callback.
    - HistoryAccessibilityID: the new constants are non-empty, pairwise distinct and prefixed "history.".
  </behavior>
  <action>
    This is the tracer: one path through every layer the plan touches (shell wiring, UIKit header, SwiftUI page, row, UIKit push), production quality, with search and the Edit-form edits left to Task 2. Consult DocumentationSearch for each UIKit and SwiftUI call before writing it (sources are in the context block).

    Step 1, RED. Create drinkpulseTests/Features/History/Header/HistoryHeaderStateTests.swift first (mirror folder rule), one Swift Testing test per bullet of the behavior block, names describing behavior (for example test_showsSearch_isFalse_onCalendar). Run BuildProject with buildForTesting true through Xcode MCP and record the compile failure naming the missing HistoryHeaderState as the red evidence; commit "[quick-261129-ggr] add failing HistoryHeaderState tests".

    Step 2, GREEN state. Create drinkpulse/Features/History/Header/HistoryHeaderState.swift: a MainActor Observable final class holding segment, searchText, scope and hasEvents with private(set) writers; an ObservationIgnored optional closure onSearchAvailabilityChange; derived filter (HistorySearchFilter built from text and scope), showsSearch, showsSearchResults, segmentIndex, scopeIndex; mutators select(_:), select(segmentIndex:), setSearchText(_:), setScope(index:), setHasEvents(_:), resetSearch(). Out-of-range indexes are ignored, never trapped (the prototype indexed allCases directly). Only a change of showsSearch calls the closure. Leaving the list segment resets the search state. Create HistoryAccessibilityID.swift: an enum of static string constants: segment is "history.segment", searchBar is "history.search.bar", searchField is "history.search.field", searchResultsHost is "history.search.resultsHost", and list is "history.list". Run the tests green and confirm the new test names appear in the run result (the test target is a file-system-synchronized folder, so the new folder needs no project file edit); commit "[quick-261129-ggr] add HistoryHeaderState".

    Step 3, navigation value. Create HistoryNavigation.swift: HistoryDestination enum with case editEvent(EditEventRoute) and case typeList(current: DrinkCategory, onSelect: a closure taking an optional DrinkCategory, matching the parameter type of DrinkTypeSelectionView exactly so Swift 6 isolation compiles without suppression); HistoryNavigation struct with push and pop closures (MainActor, defaults that do nothing, the same struct-with-closure shape as AddDrinkAction so previews and the default environment are inert); an EnvironmentValues entry named historyNavigation. If the compiler warns about the closure-bearing entry, follow the always-equal pattern of OnboardingReplayAction instead of suppressing.

    Step 4, pages and controller. Create HistoryPages.swift with two views: HistoryRootView (stored state, environment: ShellEnvironment, navigation: HistoryNavigation; body is HistoryView(state:) with the environment modifier applied directly, the historyNavigation environment, and a BrandBackdrop background that ignores safe area, because the navigation-container background modifier used by the brand list helpers has no NavigationStack to fill) and HistoryPushedPage (generic over its content view, same three wrappers, for pushed screens). Create HistoryHeader.swift: a UIViewControllerRepresentable taking environment: ShellEnvironment and an initialSegment defaulting to list; make builds a UINavigationController whose root is HistoryHostingController; update calls the controller's update(environment:) on the root. Create HistoryHostingController.swift: a final MainActor subclass of UIHostingController specialised to HistoryRootView (no type erasure anywhere in the Header folder). init(environment:initialSegment:) creates the state, calls super.init with a root view carrying a default navigation value, then replaces rootView with one carrying the real navigation whose closures hold self weakly (self cannot be captured before super.init). required init(coder:) returns nil. viewDidLoad: super, title set to String(localized: "tab.history") (keeps navigationBars["History"] and the back label), definesPresentationContext true, navigationItem.titleView is a UISegmentedControl built with init(frame:actions:) from HistorySegment.allCases (each action calls state.select), selectedSegmentIndex from state.segmentIndex, accessibilityLabel String(localized: "history.segment.picker"), accessibilityIdentifier HistoryAccessibilityID.segment. update(environment:) stores the environment and reassigns rootView. push(_:) builds the page for the destination (editEvent resolves through EditEventDestination, typeList through DrinkTypeSelectionView) inside HistoryPushedPage in a UIHostingController and calls pushViewController animated, ignoring the call while the navigation controller has a transition coordinator (a rapid second tap must not start a nested push); pop calls popViewController animated. Pushed pages receive the controller's current environment and the same navigation value, so a pushed Edit Drink can push its own type list. Do not set any edge-effect style (the owner-approved prototype ran on the system default, and a forced hard style left a stuck band on iOS 27.2). Do not log anything.

    Step 5, page. Rewrite HistoryView as the state-driven page: it takes state, keeps the existing @Query profile and earliest-event queries, vm, list page limit, visible month and selected day as @State (so Calendar month and List paging survive segment swaps, which the prototype lost), and switches on state.segment between the list content and the calendar content. Remove the bar picker, the picker-owned mirror state (pickerSegment), the delayed swap task and its delay constant (segmentSwapDelay, Task.sleep), the reduce-motion environment read that only served that delay, the navigation title and display-mode modifiers, the explicit top edge-effect style modifier, and the navigation destination registration. Restore on the body: the AddDrinkToolbarItem toolbar, dp_logViewLoad("History"), and an onChange of whether an earliest event exists (initial true) that calls state.setHasEvents. List content: NoDrinksYetView (history.emptyTitle, history.emptyDescription, wineglass) when there is no earliest event, otherwise HistoryListQueryView directly (the searchable wrapper is no longer needed). Calendar content is unchanged. HistoryView(initialSegment:) is gone; the initial segment is the state's.

    Step 6, row. Rewrite HistoryEventRow so every row is one Button calling the historyNavigation environment push with editEvent(EditEventRoute(uuid:)); no link type and no handler-present fork. The label is an HStack of EventRow and a trailing chevron styled like the existing chevron in EditEventView (footnote semibold, tertiary, hidden from accessibility); keep the accessibility hint and the historyRowActions modifier untouched. Keep the default button style so the List draws the row tap highlight (the prototype's plain style removed it); give the label the primary foreground so the accent tint does not recolor the row name. Preview with Button rows and mock events.

    Step 7, support files. Move the Debug-only HistorySearchPreviewData into HistorySearchPreviewData.swift unchanged, then delete HistorySearchableList.swift (nothing references it after Step 5; previews in HistorySearchResultsQueryView keep using the moved data). Create ShellEnvironment+Preview.swift (Debug only): a static preview factory building a ShellEnvironment from a ModelContainer with a nil health service, firstRunRevealed true, inert actions and, in Debug, an inert replayOnboarding. Create HistoryView+Previews.swift with three previews through HistoryHeader and that factory: with data, Calendar (initialSegment calendar), empty state, each ignoring safe area.

    Step 8, shell. In RootShellView replace the History tabPage entry with a dedicated page whose content wraps HistoryHeader(environment: shellEnvironment) and ignores safe area; the other three tabs keep tabPage. Passing the environment struct replaces the prototype's closure that wrapped a type-erased view.

    Step 9. BuildProject (zero warnings), run the Task 1 verify, commit "[quick-261129-ggr] UIKit History header: segment swap and row push". Keep every file at most 300 lines.
    <!-- planner-discipline-allow: pickerSegment -->
    <!-- planner-discipline-allow: segmentSwapDelay -->
    <!-- planner-discipline-allow: Task.sleep -->
    <!-- planner-discipline-allow: HistorySearchableList -->
  </action>
  <verify>
    <automated>
      Xcode MCP (workspaceIdentifier = the XcodeListWorkspaces entry whose path ends with /drinkpulse/drinkpulse.xcodeproj; run destination = the iPhone 18 Pro simulator from XcodeListRunDestinations): BuildProject succeeds and GetBuildLog with severity warning lists no warnings; RunSomeTests on drinkpulseTests HistoryHeaderStateTests (resolve identifiers with GetTestList) all pass; RunSomeTests on drinkpulseUITests HistoryInteractionUITests test_segmentSwitch_togglesListAndCalendar and test_segmentSwitch_alternatingDirection_endsInCorrectState pass (they drive tab, nav-bar segmented control and rows end to end; if one fails, dump the hierarchy and classify product bug versus stale test query; a stale query is recorded for 261129-ggs, not edited here).
      test "$(grep -c 'pickerSegment\|segmentSwapDelay\|Task\.sleep' drinkpulse/Features/History/HistoryView.swift)" = 0  # [HEAD=9 EXPECT==0]
      test "$(grep -c 'NavigationLink' drinkpulse/Features/History/Components/HistoryEventRow.swift)" = 0  # [HEAD=1 EXPECT==0]
      test "$(grep -rn 'scrollEdgeEffectStyle\|\.hard\b' drinkpulse/Features/History | wc -l | tr -d ' ')" = 0  # [HEAD=2 EXPECT==0]
      test "$(grep -rc 'HistorySearchableList' drinkpulse | awk -F: '{s+=$2} END{print s}')" = 0  # [HEAD=3 EXPECT==0]
      test "$(grep -c 'tabPage(.history' drinkpulse/Features/Shell/RootShellView.swift)" = 0  # [HEAD=1 EXPECT==0]
      test "$(cat drinkpulse/Features/History/Header/HistoryHostingController.swift 2>/dev/null | grep -c 'UIHostingController<HistoryRootView>')" -ge 1  # [HEAD=0 EXPECT>=1] the subclass is specialised to a concrete root view, no type erasure
      test "$(grep -rl 'AnyView' drinkpulse/Features/History/Header 2>/dev/null | wc -l | tr -d ' ')" = 0  # [HEAD=0 EXPECT==0 GUARD MUTATION: adding a type-erased view wrapper to any Header file turns this red]
      test "$(grep -c 'dp_logViewLoad("History")' drinkpulse/Features/History/HistoryView.swift)" -ge 1  # [HEAD=1 EXPECT>=1 GUARD MUTATION: removing the dp_logViewLoad modifier turns this red]
      test "$(find drinkpulse drinkpulseTests -name '*.swift' -not -path '*/Preview Content/*' -path '*History*' | xargs wc -l | awk '$1 > 300 && $2 != "total"' | wc -l | tr -d ' ')" = 0  # [HEAD=0 EXPECT==0 GUARD MUTATION: padding any History Swift file past 300 lines turns this red]
    </automated>
  </verify>
  <done>
    HistoryHeaderState tests are green and written first; the History tab shows the UIKit header; List and Calendar swap in one pass with no delay or mirror state; a row tap pushes Edit Drink through UIKit; the empty state, view-load log and initial segment are restored; the build has zero warnings; the searchable wrapper file is deleted and nothing references it.
  </done>
</task>

<task type="auto">
  <name>Task 2: Search drawer with scope bar and results controller; Edit Drink pop and type-list push through UIKit</name>
  <files>
    drinkpulse/Features/History/Header/HistoryHostingController.swift,
    drinkpulse/Features/History/Header/HistoryHostingController+Search.swift,
    drinkpulse/Features/History/Header/HistorySearchResultsPage.swift,
    drinkpulse/Features/History/HistoryListQueryView.swift,
    drinkpulse/Features/History/EditEventView.swift,
    drinkpulse/Features/History/EditEventView+Actions.swift
  </files>
  <read_first>
    git show df7f932 -- drinkpulse/Features/History/Prototype/HistoryUIKitHeader.swift; drinkpulse/Features/History/Header/HistoryHostingController.swift (Task 1 result); drinkpulse/Features/History/HistorySearchResultsQueryView.swift; drinkpulse/Features/History/HistorySearchFilter.swift; drinkpulse/Features/History/EditEventView.swift; drinkpulse/Features/History/EditEventView+Actions.swift; drinkpulse/Features/History/Components/DrinkTypeSelectionView.swift; drinkpulseUITests/Features/History/EditDrinkPushUITests.swift
  </read_first>
  <action>
    Consult DocumentationSearch for each search-controller call before writing it (sources are in the context block). Members that the search extension file needs are internal, not private (a private member is invisible to an extension in another file).

    Search controller. In HistoryHostingController add lazy properties: resultsHost (a UIHostingController over the results root view) and searchController (built by a factory in the Search extension file). The factory creates UISearchController(searchResultsController: resultsHost), sets searchResultsUpdater to self, automaticallyShowsSearchResultsController false, showsSearchResultsController false, scopeBarActivation onSearchActivation, searchBar.delegate to self, searchBar.placeholder String(localized: "history.search.prompt"), searchBar.scopeButtonTitles from HistorySearchScope.allCases labels, and the identifiers: searchBar gets HistoryAccessibilityID.searchBar, searchBar.searchTextField gets HistoryAccessibilityID.searchField, resultsHost.view gets HistoryAccessibilityID.searchResultsHost. If the scope bar control itself is reachable through public UISearchBar API, give it an identifier; otherwise record in the SUMMARY that it has none and that tests address its buttons by the app-owned labels All, Named and Unnamed (check the iOS 27.2 SDK UISearchBar header; do not use private API). In viewDidLoad add preferredSearchBarPlacement stacked and hidesSearchBarWhenScrolling false, set state.onSearchAvailabilityChange to call applySearchAvailability on self (weakly), and call it once. applySearchAvailability attaches the search controller to navigationItem when state.showsSearch is true and it is not attached; when false it sets the search controller inactive, clears the bar text, resets the selected scope index to 0, and detaches it. The results controller is shown only while the filter is active: after every text or scope change set searchController.showsSearchResultsController to state.showsSearchResults. UISearchResultsUpdating copies the bar text into state.setSearchText; UISearchBarDelegate copies selectedScope through state.setScope(index:) (never index the scope list directly) and, on cancel, resets the bar's scope index to 0, calls state.resetSearch and hides the results controller. update(environment:) also reassigns resultsHost.rootView.

    Results page. Create HistorySearchResultsPage.swift: HistorySearchResultsPage (reads state.filter; the profile through a limit-one FetchDescriptor query like HistoryView; its own HistoryViewModel; shows HistorySearchResultsQueryView when the filter is active and clear otherwise), HistorySearchResultsRootView (same environment, navigation and BrandBackdrop wrappers as HistoryRootView), and previews with HistorySearchPreviewData for text, scope-only and empty-result cases. Rows in the results controller push through the same navigation value, which holds the root controller weakly because the results controller has no navigation controller of its own. Keep the existing history.search.results identifier on the SwiftUI results container untouched. Add accessibilityIdentifier HistoryAccessibilityID.list to the List in HistoryListQueryView.

    Edit Drink. In EditEventView replace the type-list presentation: the type row Button now asks the historyNavigation environment to push typeList with the current category and an onSelect that writes the chosen category through a Binding to the category state (not through a captured view copy), then pops; remove the show-type-list state and the bound navigation-destination presentation with its comment. In EditEventView+Actions replace the dismiss environment read and all three calls (Save, Log Again, Delete) with the navigation pop, keeping the order in Delete (pop first, then EventActions.delete) so the placeholder never flashes a stale form. The documented SwiftUI dismiss action pops a NavigationStack or dismisses a modal presentation and has no effect on a page that is not presented, so it cannot pop a UIKit stack; the pop must be explicit.
    <!-- planner-discipline-allow: dismiss -->
    <!-- planner-discipline-allow: navigationDestination -->

    Build with zero warnings, run the Task 2 verify, commit "[quick-261129-ggr] UIKit History header: search and Edit navigation". Keep every file at most 300 lines (split the Search extension or the results page rather than exceeding it).
  </action>
  <verify>
    <automated>
      Xcode MCP: BuildProject succeeds, GetBuildLog severity warning lists no warnings; RunSomeTests on drinkpulseUITests EditDrinkPushUITests (all five tests: push with back button, save pops and shows the change, log again, delete confirms then pops, change type shows the checkmark) pass; HistoryHeaderStateTests still pass.
      test "$(grep -rn 'navigationDestination' drinkpulse/Features/History | wc -l | tr -d ' ')" = 0  # [HEAD=2 EXPECT==0]
      test "$(cat drinkpulse/Features/History/EditEventView.swift drinkpulse/Features/History/EditEventView+Actions.swift | grep -c 'dismiss')" = 0  # [HEAD=5 EXPECT==0]
      test "$(grep -rn '"history.search.bar"\|"history.search.field"\|"history.search.resultsHost"\|"history.list"\|"history.segment"' drinkpulse/Features/History | wc -l | tr -d ' ')" -ge 5  # [HEAD=0 EXPECT>=5]
      test "$(grep -rn 'print(' drinkpulse/Features/History | wc -l | tr -d ' ')" = 0  # [HEAD=0 EXPECT==0 GUARD MUTATION: a print call in any History file turns this red]
      pbx=$(git diff --name-only main -- '*.pbxproj') && test -z "$pbx"  # [HEAD=0 EXPECT==0 GUARD MUTATION: any project file or dependency edit turns this red]
      test "$(find drinkpulse -name '*.swift' -not -path '*/Preview Content/*' | xargs wc -l | awk '$1 > 300 && $2 != "total"' | wc -l | tr -d ' ')" = 0  # [HEAD=0 EXPECT==0 GUARD MUTATION: padding any Swift file past 300 lines turns this red]
    </automated>
  </verify>
  <done>
    On the List segment with events the stacked search bar and scope bar work natively, the results controller covers the page only while a filter is active, and nothing is attached on Calendar or when empty; Edit Drink Save, Log Again and Delete pop and the type list pushes and returns; every new identifier exists; EditDrinkPushUITests is green; zero warnings.
  </done>
</task>

<task type="auto">
  <name>Task 3: Simulator verification, scoped regression, ADR-0015 and living docs</name>
  <files>
    docs/decisions/0015-uikit-history-header.md,
    docs/architecture.md,
    README.md,
    .planning/PROJECT.md,
    docs/DEVLOG.md,
    .claude/context/current-focus.md,
    .claude/context/open-questions.md
  </files>
  <read_first>
    docs/decisions/0014-uikit-tab-bar-outline-icons.md (template and Apple API record format); docs/architecture.md lines 14-24, 215-300; README.md line 66; .planning/PROJECT.md lines 410-416 and 470-474; .claude/context/open-questions.md (first block and the segment-swap delay block at the end); .claude/context/current-focus.md; the tail of docs/DEVLOG.md; ~/.claude/projects/-Users-fempter-Developer-drinkpulse/memory/history-uikit-header-proto.md
  </read_first>
  <action>
    Part A, verify on the simulator through Xcode MCP only (no command-line xcodebuild, no physical device; AGENTS.md). Resolve workspaceIdentifier at runtime from XcodeListWorkspaces (the entry ending with /drinkpulse/drinkpulse.xcodeproj; never hard-code it). XcodeListRunDestinations; if the active destination is not the iPhone 18 Pro simulator, XcodeSwitchRunDestination. DeviceInteractionStartWorkspaceSession, then DeviceInteractionInstallAndRun with launch arguments -dp_onboarding_done YES -dp_uitest YES -dp_uitest_unit metric -dp_uitest_dataset search. Always take tap positions from the latest hierarchy dump, and close the session with DeviceInteractionEndSession when the checks are done. Check and record, with the observed result for each:
    1. History opens; the bar shows the List and Calendar control; tap Calendar then List three times, capturing right after each tap: the control selection and the content must change in the same capture (no waiting period). The thumb animation itself cannot be judged from stills; say so and leave the device check to the owner.
    2. Search: on List the stacked search bar shows; tapping it reveals the scope bar All, Named, Unnamed; typing guin shows only Guinness in the results controller; Named scope with empty text shows named drinks; Unnamed with text shows the unnamed explanation; Cancel hides the scope bar and returns the list. Switch to Calendar: no search UI; back to List: search bar present and empty.
    3. Rows: tap a list row, a results row and a calendar day row; each pushes Edit Drink with a Back button and the History tab bar still visible. After Back from a results row, record whether the search stays active.
    4. Edit: change the name and confirm (pops, row shows the name); Log Again (pops, a copy appears); Delete with confirmation (pops, row gone); type row pushes the type list and choosing a type returns with it shown.
    5. Empty state: relaunch with -dp_uitest_dataset empty: NoDrinksYetView shows, no search bar, the control works. GetConsoleOutput with a pattern for the History view-load line shows the log fired.
    6. Tap highlight: try to hold a press on a row with DeviceInteractionSynthesize and capture the highlight; if the tool cannot hold a press, record "not observable through the tool, owner device check" and do not claim it.
    7. Accessibility and appearance: relaunch once at the largest accessibility text size (argument -UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityExtraExtraExtraLarge) and once dark (argument -dp_color_scheme dark); record clipping of the segmented control, row legibility and backdrop on the pushed pages.
    8. Re-tapping the History tab while Edit Drink is pushed: record whether it pops to the root (the SwiftUI stack did; a nested UINavigationController may not). Record only; do not widen the scope.
    Fix defects found in Task 1 or Task 2 code (new tests first for logic defects) and re-run; record each defect and fix in the SUMMARY.

    Part B, scoped regression through RunSomeTests (resolve identifiers with GetTestList). Unit: HistoryHeaderStateTests and the existing History unit classes (HistorySearchFilterTests, HistoryViewModelTests and its extensions). UI: EditDrinkPushUITests, UIKitTabShellUITests, ShellNavigationUITests (these find navigationBars["History"]) and the History-related tests of HealthWriteHooksUITests (proves healthService reaches the rows and the pushed Edit page). Do not run RunAllTests: the owner asks before the full suite, and the AGENTS.md escalation criterion (three or more test classes affected) is therefore deferred; say so in the SUMMARY and open-questions. Coverage is not measured (the coverage command is a command-line run, not permitted); state instead that the behavior list covers every branch of HistoryHeaderState. Also read, without editing, the History UI tests and write into the SUMMARY which are expected to break and why: HistorySearchUITests and HistorySearchAccessibilityAuditUITests (system search field, Cancel position and scope queries now belong to a UIKit search controller; the audit exemptions in HistoryAuditSystemControls target the SwiftUI field), HistoryAccessibilityAuditUITests, HistoryInteractionUITests directional-transition tests (a stale comment describes the removed delay; queries may still pass), and any test that finds rows or results by their SwiftUI container type. Mark each as observed (ran) or predicted (read only).

    Part C, ADR and docs (all English; living docs are part of the change). Write docs/decisions/0015-uikit-history-header.md in the ADR-0014 layout: Status Accepted, date 2026-11-29, builds on this quick task and the prototype; Context (the delay workaround and its cause, the prototype findings, the explicit owner request versus the memory note on ADRs); Decision (numbered: UIKit-owned header with the exact structure; soft default edge effect, no forced style; native search with scope bar and results controller shown only while filtering, search attached only on List with events; single navigation path through the historyNavigation environment with explicit push and pop, because the documented SwiftUI dismiss and navigation-destination APIs are NavigationStack features; ShellEnvironment passed directly and reapplied in update; exception limited to History and listed as an exception to the SwiftUI-only rule; AGENTS.md not edited); an Apple API record table in the ADR-0014 format with the source consulted and availability read from the iOS 27.2 SDK headers or swiftinterface (write "not retrieved" rather than guess); Consequences (positive, negative and trade-offs including: pushed pages keep the environment from push time, retap-to-root result from check 8, the segmented control keeps the system font like the SwiftUI picker so AX results from check 7, the stale UI tests handed to 261129-ggs, owner device checks) and Alternatives considered with reasons (the SwiftUI toolbar control still flickered; a parent container with setContentScrollView gave wrong insets and no edge in Calendar; a forced hard edge style left a stuck band; keeping the delay; the single-List refactor was not tried).
    Update docs/architecture.md: the History folder line, the Per-tab NavigationStack bullet (History is the exception), the In-tab controls History sentences (UIKit titleView control, UISearchController with scope bar, no delay), the History container paragraph (rows are Buttons through the navigator, default edge effect) and Edit Drink's type-list sentence. Update the README tech-stack row and the PROJECT.md UIKit-exceptions sentence plus one decisions-table row for this task. In open-questions remove the History segment-swap delay block (resolved; the resolution lives in ADR-0015 and DEVLOG), extend the AGENTS.md wording question (a) to name the History header, and add one block listing the owner device checks (thumb animation on the device, tap highlight, retap-to-root, AX layout, full suite owed) whose heading does not reuse the removed block's title. Append a DEVLOG entry (date and time, what and why, rejected alternatives, open items) without touching earlier entries. Update current-focus.md to this task and its next step and correct the stale tab-bar branch wording only after confirming with git branch --contains eb9142e. Do not edit AGENTS.md.
    <!-- planner-discipline-allow: Remove the History segment-swap delay -->

    Part D, SUMMARY. Write .planning/quick/261129-ggr-productionize-the-uikit-owned-history-header-from-prototype/261129-ggr-SUMMARY.md with: what was built; the new accessibility identifiers (history.segment on the titleView control, history.search.bar, history.search.field, history.search.resultsHost, history.list, and how the scope bar is addressed) next to the unchanged existing ones; the list of History UI tests expected or observed to break and why; the simulator evidence per check; defects found and fixed; the contradiction and device-check items for the owner; no push. Commit docs "[quick-261129-ggr] ADR-0015, living docs and SUMMARY".
  </action>
  <verify>
    <automated>
      Xcode MCP: RunSomeTests on the Part B classes pass (list any failure by name; a failure caused by a stale History UI test query is recorded in the SUMMARY, not edited); BuildProject and GetBuildLog severity warning show zero warnings.
      test "$([ -f docs/decisions/0015-uikit-history-header.md ] && echo 1 || echo 0)" = 1  # [HEAD=0 EXPECT==1]
      test "$(grep -c 'Remove the History segment-swap delay' .claude/context/open-questions.md)" = 0  # [HEAD=1 EXPECT==0]
      test "$(grep -c 'ADR-0015' docs/architecture.md)" -ge 1  # [HEAD=0 EXPECT>=1]
      test "$(grep -c 'ADR-0015' README.md)" -ge 1  # [HEAD=0 EXPECT>=1]
      test "$([ -f .planning/quick/261129-ggr-productionize-the-uikit-owned-history-header-from-prototype/261129-ggr-SUMMARY.md ] && echo 1 || echo 0)" = 1  # [HEAD=0 EXPECT==1]
      agents=$(git diff --name-only main -- AGENTS.md) && test -z "$agents"  # [HEAD=0 EXPECT==0 GUARD MUTATION: any edit to AGENTS.md turns this red]
      msgs=$(git log main..HEAD --format=%B) && test "$(printf '%s' "$msgs" | grep -ci 'co-authored-by\|generated with')" = 0  # [HEAD=0 EXPECT==0 GUARD MUTATION: an AI attribution trailer in any branch commit turns this red]
    </automated>
    <human-check>Owner device check (deferred to end of phase, not a blocking checkpoint): on the physical iPhone the List and Calendar thumb slides smoothly with the immediate swap; row tap highlight visible; a pushed Edit Drink Back and swipe-back work; the owner confirms or amends the AX and retap-to-root observations recorded in ADR-0015.</human-check>
  </verify>
  <done>
    Every check in Part A has a recorded observation, defects found were fixed with their evidence in the SUMMARY, scoped regression is green or its failures are named and classified, ADR-0015 exists with Apple sources and availability, the delay open question is removed, living docs match the code, the SUMMARY lists the identifiers and the expected-to-break UI tests for 261129-ggs, and nothing is pushed.
  </done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| User text to SwiftData predicate | Search text typed in the UIKit search bar reaches HistorySearchFilter (trimmed, localizedStandardContains) and a SwiftData predicate; same path as the SwiftUI search field it replaces |
| UIKit controller to SwiftUI pages | modelContext, healthService and the shell actions cross into the page, the results page and every pushed page through ShellEnvironment |
| App to diagnostics | Any new logging could carry health data into the unified log |
| App to network | None permitted; no SDK or request may be added |

## STRIDE Threat Register

Threat IDs are unique within the quick task; T-ggr-SC is the reserved supply-chain row.

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-ggr-01 | Information disclosure | New UIKit and SwiftUI files in Features/History/Header | low | mitigate | The new files log nothing; any logging would use os.Logger with counts or enum cases only, never search text, names, notes or timestamps; verified by the print( guard and review of the diff for Logger use |
| T-ggr-02 | Tampering | Edit Drink Save, Log Again and Delete after the move to UIKit push | medium | mitigate | The SwiftUI dismiss action is not documented to pop a UIKit stack, so the three actions call an explicit navigator pop; Delete keeps pop-then-delete order; EditDrinkPushUITests (save, log again, delete, type change) and simulator check 4 prove the stale form cannot be re-saved or re-deleted |
| T-ggr-03 | Repudiation / information integrity | Apple Health write-back from pushed Edit Drink and row actions | medium | mitigate | The whole ShellEnvironment (including healthService) is applied to the page, the results page and every pushed page (the ADR-0014 defect of a dropped healthService is not repeated); HealthWriteHooksUITests History tests run in Task 3 |
| T-ggr-04 | Denial of service | Rapid taps pushing a nested navigation transition | low | mitigate | push ignores calls while the navigation controller has a transition coordinator; simulator check 3 |
| T-ggr-05 | Denial of service | Event deleted while its Edit page is on the stack | low | accept | Existing behavior: EditEventDestination resolves the uuid with a live query and shows the Drink Deleted placeholder; unchanged |
| T-ggr-06 | Information disclosure | Network or third-party SDK added by the port | high | mitigate | Only UIKit and SwiftUI are used; the diff must show no project file or dependency change (guard in Task 2 verify); AGENTS.md privacy rules apply |
| T-ggr-SC | Tampering | npm/pip/cargo installs | high | mitigate | No package-manager installs in this plan, so the package-legitimacy gate has nothing to check; any install would require a blocking human-verify checkpoint first |
</threat_model>

<verification>
- BuildProject through Xcode MCP: zero warnings (GetBuildLog severity warning).
- Scoped RunSomeTests (never RunAllTests): HistoryHeaderStateTests, existing History unit classes, EditDrinkPushUITests, HistoryInteractionUITests segment-switch tests, UIKitTabShellUITests, ShellNavigationUITests, History-related HealthWriteHooksUITests.
- Simulator walk on the iPhone 18 Pro (Task 3 Part A) with recorded observations.
- Grep gates of Tasks 1 to 3 pass; no Swift file over 300 lines (AGENTS.md find command).
- Privacy and logging review: no network call, no SDK, no print, no health data in logs; no empty catch or try-question-mark swallow in new code.
</verification>

<success_criteria>
- The History segmented control swaps content immediately; the delayed-swap workaround and its mirror state are gone.
- History bar, search with scope bar and results controller, row pushes and Edit Drink navigation all run on UIKit with the soft default edge effect.
- Empty state, view-load log, initial segment and row tap highlight restored; one navigation path for rows.
- ShellEnvironment passed directly; healthService still reaches every page.
- ADR-0015, living docs, open questions and DEVLOG updated; the delay open question resolved.
- SUMMARY lists the new accessibility identifiers and the History UI tests expected to break, ready for quick task 261129-ggs.
- Zero warnings; scoped tests green; files at most 300 lines; local commits only, no push.
</success_criteria>

<output>
Create `.planning/quick/261129-ggr-productionize-the-uikit-owned-history-header-from-prototype/261129-ggr-SUMMARY.md` when done
</output>
