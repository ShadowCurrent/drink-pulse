import Foundation
@testable import drinkpulse

/// TEST TARGET ONLY. Runs the real file operations of a move, writes each one down and can stop at one
/// of them like a killed process: from there on every operation fails, `remove` included, so no cleanup runs.
/// `exists` and `size` only read and are not written down. Used from one thread.
nonisolated final class MoveRecorder: @unchecked Sendable {
    enum Kind: String { case list, makeDirectory, copy, compare, sync, move, remove, write }

    struct Operation: CustomStringConvertible {
        let kind: Kind
        /// The item that the operation creates, reads or removes. For a copy or a rename it is the new one.
        let url: URL

        var description: String { "\(kind.rawValue) \(url.lastPathComponent)" }

        /// The moments at which a kill leaves different files behind.
        var moments: [Moment] {
            switch kind {
            case .copy, .remove: [.before, .halfway, .after]
            case .makeDirectory, .move, .write: [.before, .after]
            case .list, .compare, .sync: [.before]
            }
        }
    }

    enum Moment { case before, halfway, after }

    struct Stop: CustomStringConvertible {
        let index: Int
        let moment: Moment
        let operation: Operation

        var description: String { "\(moment) \(index) \(operation)" }
    }

    struct Stopped: Error {}

    private(set) var operations: [Operation] = []
    private(set) var isStopped = false
    private let stop: Stop?

    init(stop: Stop? = nil) {
        self.stop = stop
    }

    /// Every place where a second run with the same start could stop.
    var possibleStops: [Stop] {
        operations.enumerated().flatMap { index, operation in
            operation.moments.map { Stop(index: index, moment: $0, operation: operation) }
        }
    }

    var ops: StoreFileOps {
        let live = StoreFileOps.live
        return StoreFileOps(
            copy: { source, copy in
                try self.perform(.copy, copy, halfway: {
                    let data = try Data(contentsOf: source)
                    try data.prefix(data.count / 2).write(to: copy)
                }, work: { try live.copy(source, copy) })
            },
            move: { source, target in try self.perform(.move, target) { try live.move(source, target) } },
            remove: { url in
                try self.perform(.remove, url, halfway: {
                    let first = try live.listDirectory(url).min()
                    if let first { try live.remove(url.appending(path: first)) }
                }, work: { try live.remove(url) })
            },
            exists: live.exists,
            size: live.size,
            contentsEqual: { source, copy in
                // Cannot throw. A stopped process never gets the answer, so it must not be "equal".
                (try? self.perform(.compare, copy) { live.contentsEqual(source, copy) }) ?? false
            },
            makeDirectory: { url in try self.perform(.makeDirectory, url) { try live.makeDirectory(url) } },
            listDirectory: { url in try self.perform(.list, url) { try live.listDirectory(url) } }
        )
    }

    /// Does not flush anything: a test cannot cut the power, and hundreds of real flushes take minutes.
    func sync(_ url: URL) throws {
        try perform(.sync, url) {}
    }

    /// An atomic write, so there is no half of it.
    func write(_ data: Data, to url: URL) throws {
        try perform(.write, url) { try data.write(to: url, options: .atomic) }
    }

    private func perform<T>(
        _ kind: Kind, _ url: URL, halfway: () throws -> Void = {}, work: () throws -> T
    ) throws -> T {
        guard !isStopped else { throw Stopped() }
        operations.append(Operation(kind: kind, url: url))
        guard let stop, stop.index == operations.count - 1 else { return try work() }
        isStopped = true
        switch stop.moment {
        case .before: break
        case .halfway: try halfway()
        case .after: _ = try work()
        }
        throw Stopped()
    }
}
