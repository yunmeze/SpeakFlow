import Foundation
import Network

final class LocalWebServer {
    private var listener: NWListener?
    private let htmlData: Data
    private(set) var port: UInt16 = 0
    private let queue = DispatchQueue(label: "com.speakflow.localserver")

    init(htmlString: String) {
        self.htmlData = Data(htmlString.utf8)
    }

    func start(completion: @escaping (UInt16) -> Void) {
        do {
            let params = NWParameters.tcp
            let chosenListener: NWListener
            if let fixedPort = NWEndpoint.Port(rawValue: 18420),
               let fixed = try? NWListener(using: params, on: fixedPort) {
                chosenListener = fixed
            } else {
                chosenListener = try NWListener(using: params, on: .any)
            }
            self.listener = chosenListener

            var notified = false
            chosenListener.stateUpdateHandler = { [weak self] state in
                guard let self = self else { return }
                if case .ready = state, let actualPort = self.listener?.port?.rawValue, !notified {
                    notified = true
                    self.port = actualPort
                    DispatchQueue.main.async {
                        completion(actualPort)
                    }
                }
            }

            chosenListener.newConnectionHandler = { [weak self] connection in
                self?.handleConnection(connection)
            }

            chosenListener.start(queue: queue)
        } catch {
            print("LocalWebServer start error: \(error)")
        }
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 16384) { [weak self] _, _, _, _ in
            guard let self = self else {
                connection.cancel()
                return
            }
            let header = "HTTP/1.1 200 OK\r\n" +
                "Content-Type: text/html; charset=utf-8\r\n" +
                "Content-Length: \(self.htmlData.count)\r\n" +
                "Cache-Control: no-store\r\n" +
                "Connection: close\r\n\r\n"
            var payload = Data(header.utf8)
            payload.append(self.htmlData)
            connection.send(content: payload, completion: .contentProcessed { _ in
                connection.cancel()
            })
        }
    }
}
