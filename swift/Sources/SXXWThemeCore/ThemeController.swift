import Foundation

/// Host adapters may use a file, preferences, or another store. Return only after IO completes.
/// Sharing a storage key between controllers requires a host-owned conflict policy.
public protocol SXXWThemeStorage: AnyObject {
    func load() async throws -> Data?
    func save(_ data: Data) async throws
}

public struct SXXWThemeState {
    public let configuration: SXXWThemeConfiguration
    public let isRestoring: Bool
    public let pendingWrites: Int
    public let lastError: String?
}

@available(macOS 10.15, *)
@MainActor
public final class SXXWThemeObservation {
    private var cancellation: (() -> Void)?
    internal init(_ cancellation: @escaping () -> Void) { self.cancellation = cancellation }
    public func cancel() {
        cancellation?()
        cancellation = nil
    }
    deinit {
        if let cancellation {
            Task { @MainActor in cancellation() }
        }
    }
}

/// One controller per theme scope. Mutation is immediate; optional storage is FIFO.
/// No singleton, UI framework, or implicit disk access.
@available(macOS 10.15, *)
@MainActor
public final class SXXWThemeController {
    public private(set) var configuration: SXXWThemeConfiguration
    public private(set) var isRestoring = false
    public private(set) var lastError: String?
    public private(set) var pendingWrites = 0
    public private(set) var isDisposed = false

    private let initial: SXXWThemeConfiguration
    private let storage: SXXWThemeStorage?
    private var revision: UInt64 = 0
    private var notificationGeneration: UInt64 = 0
    private var observers: [UUID: (SXXWThemeState) -> Void] = [:]
    private var observerOrder: [UUID] = []
    private var writeTail: Task<Void, Never>?
    private var restoreTask: Task<Void, Never>?

    public init(initial: SXXWThemeConfiguration = .init(), storage: SXXWThemeStorage? = nil) {
        self.initial = initial
        self.configuration = initial
        self.storage = storage
    }

    public var state: SXXWThemeState {
        .init(configuration: configuration, isRestoring: isRestoring,
              pendingWrites: pendingWrites, lastError: lastError)
    }

    /// Keep the returned token alive; cancel it to detach this observer only.
    public func observe(deliverCurrent: Bool = true, _ callback: @escaping (SXXWThemeState) -> Void) throws -> SXXWThemeObservation {
        try requireAlive()
        let id = UUID()
        observers[id] = callback
        observerOrder.append(id)
        let token = SXXWThemeObservation { [weak self] in
            self?.observers[id] = nil
            self?.observerOrder.removeAll { $0 == id }
        }
        if deliverCurrent { callback(state) }
        return token
    }

    public func update(_ value: SXXWThemeConfiguration) throws {
        try requireAlive()
        // An explicit unchanged selection also wins over a pending restore.
        revision &+= 1
        configuration = value
        try persist()
    }

    public func setMode(_ value: SXXWThemeMode) throws { try update(configuration.withMode(value)) }
    public func reset() throws { try update(initial) }

    /// Retry the current snapshot. Storage errors are observable and do not throw asynchronously.
    public func persist() throws {
        try requireAlive()
        guard let storage else { notify(); return }
        let data = try JSONEncoder().encode(Preferences(configuration: configuration))
        let previous = writeTail
        pendingWrites += 1
        writeTail = Task { [weak self] in
            await previous?.value
            var errorMessage: String?
            do { try await storage.save(data) }
            catch { errorMessage = error.localizedDescription }
            guard let self else { return }
            self.pendingWrites -= 1
            guard !self.isDisposed else { return }
            self.lastError = errorMessage
            self.notify()
        }
        // Assign the tail before callbacks: observers may synchronously mutate again.
        notify()
    }

    /// Concurrent callers share a load. Late results never overwrite a newer mutation.
    public func restore() async throws {
        try requireAlive()
        if let restoreTask { await restoreTask.value; return }
        let observedRevision = revision
        let previous = writeTail
        let storage = storage
        isRestoring = true
        notify()
        let task = Task { [weak self] in
            await previous?.value
            do {
                let data = try await storage?.load()
                let restored = try data.map { try JSONDecoder().decode(Preferences.self, from: $0).configuration }
                guard let self, !self.isDisposed, self.revision == observedRevision else { return }
                if let restored { self.configuration = restored }
                self.lastError = nil
            } catch {
                guard let self, !self.isDisposed, self.revision == observedRevision else { return }
                self.lastError = error.localizedDescription
            }
        }
        restoreTask = task
        await task.value
        restoreTask = nil
        isRestoring = false
        notify()
    }

    /// Wait for saves already enqueued when called. Later writes are outside this wait.
    public func flush() async { let pending = writeTail; await pending?.value }

    /// Stops observations and invalidates restore. Already enqueued saves continue.
    public func dispose() {
        guard !isDisposed else { return }
        isDisposed = true
        revision &+= 1
        observers.removeAll()
        observerOrder.removeAll()
        isRestoring = false
        restoreTask?.cancel()
    }

    private func requireAlive() throws { if isDisposed { throw SXXWThemeError.disposed } }
    private func notify() {
        guard !isDisposed else { return }
        notificationGeneration &+= 1
        let generation = notificationGeneration
        let snapshot = state
        for id in observerOrder {
            // A callback may synchronously update, dispose, or detach another observer.
            // Never deliver the outer stale snapshot after a nested newer notification.
            guard !isDisposed, notificationGeneration == generation else { break }
            observers[id]?(snapshot)
        }
    }

    private struct Preferences: Codable {
        let version: Int
        let configuration: SXXWThemeConfiguration
        init(configuration: SXXWThemeConfiguration) { version = 1; self.configuration = configuration }
        init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            let version = try values.decode(Int.self, forKey: .version)
            guard version == 1 else { throw SXXWThemeError.unsupportedVersion(version) }
            self.version = version
            configuration = try values.decode(SXXWThemeConfiguration.self, forKey: .configuration)
        }
    }
}
