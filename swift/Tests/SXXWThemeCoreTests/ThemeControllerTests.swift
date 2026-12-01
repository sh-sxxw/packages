import XCTest
@testable import SXXWThemeCore

final class ThemeConfigurationTests: XCTestCase {
    func testColorValidationAndFloatingPointAlpha() throws {
        let color = try SXXWColor(red: 10.0 / 255, green: 124.0 / 255, blue: 1, alpha: 0.14)
        XCTAssertEqual(try JSONDecoder().decode(SXXWColor.self, from: JSONEncoder().encode(color)), color)
        XCTAssertEqual(color.alpha, 0.14, accuracy: 1e-15)
        XCTAssertThrowsError(try SXXWColor(red: .nan, green: 0, blue: 0))
        XCTAssertThrowsError(try SXXWColor(hex: "#12345z"))
        XCTAssertEqual(try SXXWColor(hex: "#12345680").alpha, 128.0 / 255)
    }

    func testImmutableOverrideClearingAndValidation() throws {
        let color = try SXXWColor(hex: "#ff0044")
        let changed = try SXXWThemeOverrides.empty.withColor(.brandDefault, color)
        XCTAssertTrue(SXXWThemeOverrides.empty.colors.isEmpty)
        XCTAssertEqual(changed.colors["brandDefault"], color)
        XCTAssertTrue(try changed.withColor(.brandDefault, nil).colors.isEmpty)
        XCTAssertThrowsError(try changed.withScalar("font.size.s14", 0))
        XCTAssertThrowsError(try changed.withScalar("typography.bodyMedium.size", 0))
        XCTAssertThrowsError(try changed.withScalar("control.height", 0))
        XCTAssertThrowsError(try changed.withScalar("font.weight.body", 901))
        XCTAssertThrowsError(try changed.withScalar("radius.circle", 0.6))
        XCTAssertThrowsError(try changed.withScalar("breakpoint.mobile", 1100))
        XCTAssertNoThrow(try changed.withScalar("motion.curve.easeSpring.y1", -0.5))
        XCTAssertThrowsError(try changed.withScalar("motion.curve.easeSpring.x1", -0.5))
        XCTAssertThrowsError(try changed.withScalar("radius.button", -.infinity))
        XCTAssertThrowsError(try changed.withScalar("not.a.token", 4))
        XCTAssertThrowsError(try changed.withSemanticColor("trade.long", color))
        XCTAssertThrowsError(try changed.withSemanticColor("trade.long", nil))
        XCTAssertThrowsError(try changed.withScalar("unknown", nil))
    }

    func testLocalMergeDoesNotMutateParentOrOtherAppearance() throws {
        let parent = try SXXWThemeOverrides.empty.withScalar("spacing.base", 20)
        let local = try SXXWThemeOverrides.empty.withScalar("radius.button", 12)
        let merged = try parent.merging(local)
        XCTAssertEqual(merged.scalars["spacing.base"], 20)
        XCTAssertEqual(merged.scalars["radius.button"], 12)
        XCTAssertNil(parent.scalars["radius.button"])
        let configuration = SXXWThemeConfiguration().withOverrides(merged, for: .dark)
        XCTAssertTrue(configuration.light.scalars.isEmpty)
        XCTAssertEqual(configuration.dark, merged)
    }

    func testDecodingCannotBypassOverrideValidation() throws {
        let json = Data(#"{"colors":{},"componentColors":{},"semanticColors":{},"scalars":{"radius.button":-4}}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(SXXWThemeOverrides.self, from: json))
    }
}

@available(macOS 10.15, *)
@MainActor
private final class ControlledStorage: SXXWThemeStorage {
    enum Failure: Error { case write }
    var data: Data?
    var suspendLoad = false
    var loadCount = 0
    var loadContinuation: CheckedContinuation<Data?, Error>?
    var holdFirstSave = false
    var saveContinuation: CheckedContinuation<Void, Never>?
    var failNextSave = false
    var started: [Data] = []
    var completed: [Data] = []

    func load() async throws -> Data? {
        loadCount += 1
        if suspendLoad { return try await withCheckedThrowingContinuation { loadContinuation = $0 } }
        return data
    }

    func save(_ data: Data) async throws {
        started.append(data)
        if holdFirstSave && started.count == 1 {
            await withCheckedContinuation { saveContinuation = $0 }
        }
        if failNextSave { failNextSave = false; throw Failure.write }
        self.data = data
        completed.append(data)
    }

    func finishLoad(_ value: Data?) {
        loadContinuation?.resume(returning: value)
        loadContinuation = nil
    }

    func releaseSave() { saveContinuation?.resume(); saveContinuation = nil }
}

@available(macOS 10.15, *)
final class ThemeControllerTests: XCTestCase {
    @MainActor
    private func waitUntil(_ condition: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        for _ in 0..<1000 {
            if condition() { return }
            await Task.yield()
        }
        XCTFail("Expected asynchronous state was not reached", file: file, line: line)
    }

    @MainActor
    private func stored(_ configuration: SXXWThemeConfiguration) throws -> Data {
        struct Envelope: Encodable { let version = 1; let configuration: SXXWThemeConfiguration }
        return try JSONEncoder().encode(Envelope(configuration: configuration))
    }

    private func mode(in data: Data) throws -> String {
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try XCTUnwrap((json["configuration"] as? [String: Any])?["mode"] as? String)
    }

    @MainActor
    func testSlowRestoreCannotOverwriteEvenUnchangedUserChoice() async throws {
        let storage = ControlledStorage()
        storage.suspendLoad = true
        let controller = SXXWThemeController(storage: storage)
        let restore = Task { try await controller.restore() }
        await waitUntil { storage.loadContinuation != nil }
        try controller.setMode(.system)
        storage.finishLoad(try stored(.init(mode: .dark)))
        try await restore.value
        await controller.flush()
        XCTAssertEqual(controller.configuration.mode, .system)
        XCTAssertFalse(controller.isRestoring)
    }

    @MainActor
    func testConcurrentRestoreSharesOneLoad() async throws {
        let storage = ControlledStorage()
        storage.suspendLoad = true
        let controller = SXXWThemeController(storage: storage)
        let first = Task { try await controller.restore() }
        await waitUntil { storage.loadContinuation != nil }
        let second = Task { try await controller.restore() }
        await Task.yield()
        storage.finishLoad(try stored(.init(mode: .light)))
        try await first.value
        try await second.value
        XCTAssertEqual(storage.loadCount, 1)
        XCTAssertEqual(controller.configuration.mode, .light)
    }

    @MainActor
    func testInvalidPreferencesPreserveCurrentStateAndRetryRestores() async throws {
        let storage = ControlledStorage()
        storage.data = Data(#"{"version":999,"configuration":{}}"#.utf8)
        let controller = SXXWThemeController(initial: .init(mode: .light), storage: storage)
        try await controller.restore()
        XCTAssertEqual(controller.configuration.mode, .light)
        XCTAssertNotNil(controller.lastError)
        storage.data = try stored(.init(mode: .dark))
        try await controller.restore()
        XCTAssertEqual(controller.configuration.mode, .dark)
        XCTAssertNil(controller.lastError)
    }

    @MainActor
    func testRapidWritesRemainFIFOAndMutationIsImmediate() async throws {
        let storage = ControlledStorage()
        storage.holdFirstSave = true
        let controller = SXXWThemeController(storage: storage)
        try controller.setMode(.light)
        try controller.setMode(.dark)
        XCTAssertEqual(controller.configuration.mode, .dark)
        await waitUntil { storage.saveContinuation != nil }
        XCTAssertEqual(storage.started.count, 1)
        storage.releaseSave()
        await controller.flush()
        XCTAssertEqual(try storage.completed.map(mode(in:)), ["light", "dark"])
        XCTAssertEqual(controller.pendingWrites, 0)
    }

    @MainActor
    func testWriteFailureDoesNotPoisonNextSave() async throws {
        let storage = ControlledStorage()
        storage.failNextSave = true
        let controller = SXXWThemeController(storage: storage)
        try controller.setMode(.dark)
        await controller.flush()
        XCTAssertNotNil(controller.lastError)
        XCTAssertEqual(controller.configuration.mode, .dark)
        try controller.persist()
        await controller.flush()
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(storage.completed.count, 1)
    }

    @MainActor
    func testReentrantObserverCannotReorderOrReplaceWriteSnapshots() async throws {
        let storage = ControlledStorage()
        let controller = SXXWThemeController(storage: storage)
        var changed = false
        let observation = try controller.observe(deliverCurrent: false) { state in
            if !changed && state.configuration.mode == .light {
                changed = true
                try? controller.setMode(.dark)
            }
        }
        try controller.setMode(.light)
        await controller.flush()
        XCTAssertEqual(try storage.completed.map(mode(in:)), ["light", "dark"])
        observation.cancel()
    }

    @MainActor
    func testReentrantNotificationCannotLeaveLaterObserverOnStaleSnapshot() throws {
        let controller = SXXWThemeController()
        var changed = false
        var received: [SXXWThemeMode] = []
        let first = try controller.observe(deliverCurrent: false) { state in
            if !changed && state.configuration.mode == .light {
                changed = true
                try? controller.setMode(.dark)
            }
        }
        let second = try controller.observe(deliverCurrent: false) { received.append($0.configuration.mode) }
        try controller.setMode(.light)
        XCTAssertEqual(received, [.dark])
        first.cancel()
        second.cancel()
    }

    @MainActor
    func testObserverIsolationResetAndCancellation() throws {
        let first = SXXWThemeController(initial: .init(mode: .light))
        let second = SXXWThemeController()
        var changes = 0
        let observation = try first.observe(deliverCurrent: false) { _ in changes += 1 }
        try first.setMode(.dark)
        XCTAssertEqual(second.configuration.mode, .system)
        try first.reset()
        XCTAssertEqual(first.configuration.mode, .light)
        observation.cancel()
        try first.setMode(.system)
        XCTAssertEqual(changes, 2)
    }

    @MainActor
    func testDisposeSuppressesNotificationsButFinishesAcceptedWrites() async throws {
        let storage = ControlledStorage()
        storage.holdFirstSave = true
        let controller = SXXWThemeController(storage: storage)
        var changes = 0
        let observation = try controller.observe(deliverCurrent: false) { _ in changes += 1 }
        try controller.setMode(.dark)
        await waitUntil { storage.saveContinuation != nil }
        controller.dispose()
        let before = changes
        storage.releaseSave()
        await controller.flush()
        XCTAssertEqual(storage.completed.count, 1)
        XCTAssertEqual(changes, before)
        XCTAssertThrowsError(try controller.setMode(.light))
        observation.cancel()
    }
}
