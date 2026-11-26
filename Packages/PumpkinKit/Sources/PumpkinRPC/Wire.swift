import Foundation
import PumpkinDomain

// Everything below is `internal`: the wire format, the transports and the fake
// server. The app can't depend on any of it, by construction.

enum RPCMethod: String, Codable, Sendable {
    case availablePumpkins = "patch.availablePumpkins"
    case sendThanks = "thanks.send"
}

struct EmptyParams: Codable, Sendable {}

/// A tiny JSON-RPC-style envelope.
struct RPCRequest: Codable, Sendable {
    let id: UUID
    let method: RPCMethod
    let params: Data

    init<P: Encodable>(id: UUID = UUID(), method: RPCMethod, params: P) throws {
        self.id = id
        self.method = method
        self.params = try JSONEncoder.rpc.encode(params)
    }
}

struct RPCResponse: Codable, Sendable {
    let id: UUID
    let result: Data?
    let error: String?
}

// MARK: - Transports

protocol Transport: Sendable {
    func roundTrip(_ request: Data) async throws -> Data
}

struct LocalTransport: Transport {
    let server: PatchServer
    let latency: Duration

    func roundTrip(_ request: Data) async throws -> Data {
        try await Task.sleep(for: latency)
        return await server.handle(request)
    }
}

struct HTTPTransport: Transport {
    let endpoint: URL
    let session: URLSession

    func roundTrip(_ request: Data) async throws -> Data {
        var urlRequest = URLRequest(url: endpoint)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = request
        let (data, response) = try await session.data(for: urlRequest)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw PumpkinRPCError.badStatus(http.statusCode)
        }
        return data
    }
}

// MARK: - The fake pumpkin patch

/// An in-process "server". It decodes real JSON, so the client code path is
/// identical to talking to a remote one.
actor PatchServer {
    private var sentCount = 0

    func handle(_ requestData: Data) -> Data {
        let request: RPCRequest
        do {
            request = try JSONDecoder.rpc.decode(RPCRequest.self, from: requestData)
        } catch {
            return encode(RPCResponse(id: UUID(), result: nil, error: "Malformed request"))
        }

        do {
            let result: Data
            switch request.method {
            case .availablePumpkins:
                result = try JSONEncoder.rpc.encode(Pumpkin.allCases)
            case .sendThanks:
                let note = try JSONDecoder.rpc.decode(ThankYouNote.self, from: request.params)
                guard NoteRules.canSave(recipient: note.recipient, message: note.message) else {
                    return encode(RPCResponse(id: request.id, result: nil, error: "A thank-you needs a name and a few words."))
                }
                sentCount += 1
                let receipt = DeliveryReceipt(
                    noteID: note.id,
                    deliveredTo: note.recipient,
                    confirmation: "PATCH-\(String(format: "%04d", sentCount))"
                )
                result = try JSONEncoder.rpc.encode(receipt)
            }
            return encode(RPCResponse(id: request.id, result: result, error: nil))
        } catch {
            return encode(RPCResponse(id: request.id, result: nil, error: "Bad params for \(request.method.rawValue)"))
        }
    }

    private func encode(_ response: RPCResponse) -> Data {
        (try? JSONEncoder.rpc.encode(response)) ?? Data()
    }
}

extension JSONEncoder {
    static var rpc: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.dataEncodingStrategy = .base64
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }
}

extension JSONDecoder {
    static var rpc: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        decoder.dataDecodingStrategy = .base64
        return decoder
    }
}
