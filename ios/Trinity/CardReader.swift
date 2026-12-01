import CoreNFC
import Foundation

/// Reads a card's UID with the system NFC sheet. `respond` sees the UID while the sheet is
/// still up, so success or a rejection ("That's not Kitchen") shows right on it.
@MainActor final class CardReader: NSObject {
    enum Reply { case ok(String), fail(String) }
    struct Rejected: Error {}

    static let shared = CardReader()

    private var session: NFCTagReaderSession?
    private var continuation: CheckedContinuation<String, Error>?
    private var respond: ((String) -> Reply)?

    func scan(_ prompt: String, respond: @escaping (String) -> Reply = { _ in .ok("Got it") }) async throws -> String {
        #if targetEnvironment(simulator)
        let uid = UserDefaults.standard.string(forKey: "fakeUID") ?? "04:A2:1F:7C:55:61:80"
        if case .fail = respond(uid) { throw Rejected() }
        return uid
        #else
        guard NFCTagReaderSession.readingAvailable else { throw Rejected() }
        finish(.failure(CancellationError()))
        return try await withCheckedThrowingContinuation { c in
            continuation = c
            self.respond = respond
            session = NFCTagReaderSession(pollingOption: [.iso14443, .iso15693], delegate: self, queue: .main)
            session?.alertMessage = prompt
            session?.begin()
        }
        #endif
    }

    private func finish(_ result: Result<String, Error>) {
        let c = continuation
        continuation = nil
        respond = nil
        c?.resume(with: result)
    }

    fileprivate func detected(_ tags: [NFCTag], in session: NFCTagReaderSession) {
        guard let tag = tags.first else { return }
        session.connect(to: tag) { [weak self] error in
            MainActor.assumeIsolated {
                guard let self else { return }
                if error != nil { session.restartPolling(); return }
                let id: Data = switch tag {
                case .miFare(let t): t.identifier
                case .iso7816(let t): t.identifier
                case .iso15693(let t): t.identifier
                case .feliCa(let t): t.currentIDm
                @unknown default: Data()
                }
                let uid = id.map { String(format: "%02X", $0) }.joined(separator: ":")
                switch self.respond?(uid) ?? .ok("Got it") {
                case .ok(let message):
                    session.alertMessage = message
                    session.invalidate()
                    self.finish(.success(uid))
                case .fail(let message):
                    session.invalidate(errorMessage: message)
                    self.finish(.failure(Rejected()))
                }
            }
        }
    }
}

extension CardReader: NFCTagReaderSessionDelegate {
    nonisolated func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {}

    nonisolated func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: Error) {
        MainActor.assumeIsolated { finish(.failure(error)) }
    }

    nonisolated func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
        MainActor.assumeIsolated { detected(tags, in: session) }
    }
}
