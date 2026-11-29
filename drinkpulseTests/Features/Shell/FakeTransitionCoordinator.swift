import UIKit

/// A scripted `UIViewControllerTransitionCoordinator`: the test decides whether the alongside
/// animation is accepted, when it runs and how the transition ends (finished or cancelled).
final class FakeTransitionCoordinator: NSObject, UIViewControllerTransitionCoordinator {
    typealias Block = (any UIViewControllerTransitionCoordinatorContext) -> Void

    let startsAnimation: Bool
    private(set) var animateCallCount = 0
    private var animation: Block?
    private var completion: Block?

    init(startsAnimation: Bool = true) {
        self.startsAnimation = startsAnimation
    }

    /// Runs the registered alongside animation, as UIKit does while the transition plays.
    func runAnimation() { animation?(self) }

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
    func notifyWhenInteractionChanges(_ handler: @escaping Block) {}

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
    var isInteractive: Bool { true }
    var initiallyInteractive: Bool { true }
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
