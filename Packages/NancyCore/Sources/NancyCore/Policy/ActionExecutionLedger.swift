import Foundation

/// In-memory idempotency guard ensuring rapid taps never create duplicate
/// calendar entries. Failed actions require explicit retry preparation.
public actor ActionExecutionLedger {
    public enum State: Equatable, Sendable {
        case executing
        case completed(ActionReceipt)
        case failed(String)
    }

    private var states: [String: State] = [:]

    public init() {}

    @discardableResult
    public func begin(proposalID: String) -> Bool {
        guard states[proposalID] == nil else { return false }
        states[proposalID] = .executing
        return true
    }

    public func complete(_ receipt: ActionReceipt) {
        states[receipt.proposalID] = .completed(receipt)
    }

    public func fail(proposalID: String, reason: String) {
        states[proposalID] = .failed(reason)
    }

    public func state(for proposalID: String) -> State? {
        states[proposalID]
    }

    @discardableResult
    public func prepareRetry(proposalID: String) -> Bool {
        guard case .failed = states[proposalID] else { return false }
        states[proposalID] = nil
        return true
    }

    public func resetAfterUndo(proposalID: String) {
        states[proposalID] = nil
    }
}
