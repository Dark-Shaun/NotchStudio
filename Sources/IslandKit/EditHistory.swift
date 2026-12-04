/// Undo/redo over small value snapshots, capped so memory stays flat in long sessions.
public struct EditHistory<Value: Equatable & Sendable>: Sendable {
    /// Default number of undo steps kept.
    public static var defaultCapacity: Int { 100 }

    public private(set) var present: Value
    private var past: [Value] = []
    private var future: [Value] = []
    private let capacity: Int
    /// The key of the last recorded edit, so a run of same-kind edits becomes one step.
    private var lastKey: String?

    public init(_ initial: Value, capacity: Int = defaultCapacity) {
        precondition(capacity > 0, "History needs room for at least one step")
        self.present = initial
        self.capacity = capacity
    }

    public var canUndo: Bool { !past.isEmpty }
    public var canRedo: Bool { !future.isEmpty }

    /// Makes `value` the present. Recording the current value again is not a step.
    /// Edits sharing a non-nil `coalescingKey` in a row (typing a name, dragging a color) merge
    /// into one undo step; any other edit, undo or redo starts a new one.
    public mutating func record(_ value: Value, coalescingKey: String? = nil) {
        guard value != present else { return }
        defer { lastKey = coalescingKey }
        if let coalescingKey, coalescingKey == lastKey, canUndo {
            future.removeAll()
            present = value
            return
        }
        past.append(present)
        if past.count > capacity {
            past.removeFirst(past.count - capacity)
        }
        future.removeAll()
        present = value
    }

    /// Steps back. Returns the new present, or `nil` when there is nothing to undo.
    @discardableResult
    public mutating func undo() -> Value? {
        guard let previous = past.popLast() else { return nil }
        lastKey = nil
        future.append(present)
        present = previous
        return previous
    }

    /// Steps forward. Returns the new present, or `nil` when there is nothing to redo.
    @discardableResult
    public mutating func redo() -> Value? {
        guard let next = future.popLast() else { return nil }
        lastKey = nil
        past.append(present)
        present = next
        return next
    }
}
