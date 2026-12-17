import UIKit

/// A scripted `UIViewControllerTransitionCoordinator`: the test decides whether the alongside
/// animation is accepted, when it runs, when the finger lifts and how the transition ends
/// (finished or cancelled).
final class FakeTransitionCoordinator: NSObject, UIViewControllerTransitionCoordinator {
    typealias Block = (any UIViewControllerTransitionCoordinatorContext) -> Void

    let startsAnimation: Bool
    private(set) var animateCallCount = 0
    private var animation: Block?
    private var completion: Block?
    private var interactionHandlers: [Block] = []

    init(startsAnimation: Bool = true, isInteractive: Bool = true) {
        self.startsAnimation = startsAnimation
        self.isInteractive = isInteractive
        initiallyInteractive = isInteractive
    }

    /// Runs the registered alongside animation, as UIKit does while the transition plays.
    func runAnimation() { animation?(self) }

    /// Lifts the finger: the rest of the transition, or its way back, plays on its own.
    func release(cancelled: Bool) {
        isInteractive = false
        isCancelled = cancelled
        interactionHandlers.forEach { $0(self) }
    }

    /// Ends the transition and runs the registered completion.
    func finish(cancelled: Bool) {
        isCancelled = cancelled
        completion?(self)
    }

    func animateAlongsideTransition(
        in view: UIView?, animation: Block?, completion: Block? = nil
    ) -> Bool {
        register(animation, completion)
    }

    func animate(alongsideTransition animation: Block?, completion: Block? = nil) -> Bool {
        register(animation, completion)
    }

    func notifyWhenInteractionEnds(_ handler: @escaping Block) {}
    func notifyWhenInteractionChanges(_ handler: @escaping Block) { interactionHandlers.append(handler) }

    private func register(_ animation: Block?, _ completion: Block?) -> Bool {
        animateCallCount += 1
        guard startsAnimation else { return false }
        self.animation = animation
        self.completion = completion
        return true
    }

    // MARK: UIViewControllerTransitionCoordinatorContext

    var isCancelled = false
    var isAnimated: Bool { true }
    private(set) var isInteractive: Bool
    let initiallyInteractive: Bool
    var isInterruptible: Bool { false }
    var presentationStyle: UIModalPresentationStyle { .none }
    var transitionDuration: TimeInterval { 0.35 }
    var percentComplete: CGFloat { 0 }
    var completionVelocity: CGFloat { 1 }
    var completionCurve: UIView.AnimationCurve { .linear }
    var targetTransform: CGAffineTransform { .identity }
    let containerView = UIView()

    func viewController(forKey key: UITransitionContextViewControllerKey) -> UIViewController? { nil }
    func view(forKey key: UITransitionContextViewKey) -> UIView? { nil }
}
