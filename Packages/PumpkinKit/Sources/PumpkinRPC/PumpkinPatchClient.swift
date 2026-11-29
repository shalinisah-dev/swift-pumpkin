import Foundation
import PumpkinDomain

/// The RPC FACADE: the only public type in this module.
///
/// Callers ask for pumpkins and send thanks. They never see envelopes, method
/// names, JSON or transports. `local()` runs a real JSON round-trip against an
/// in-process server, so the app works offline. `http(baseURL:)` speaks the
/// same protocol over URLSession.
public final class PumpkinPatchClient: PumpkinCatalogProviding, ThanksSending {
  private let transport: any Transport
  private let wireLog: (@Sendable (String) -> Void)?

  init(transport: any Transport, wireLog: (@Sendable (String) -> Void)?) {
    self.transport = transport
    self.wireLog = wireLog
  }

  /// In-process server with simulated latency. `wireLog`, if set, receives the
  /// raw JSON for teaching demos; the facade hides it by default.
  public static func local(
    latency: Duration = .milliseconds(350),
    wireLog: (@Sendable (String) -> Void)? = nil
  ) -> PumpkinPatchClient {
    PumpkinPatchClient(
      transport: LocalTransport(server: PatchServer(), latency: latency), wireLog: wireLog)
  }

  /// Same protocol over HTTP: POST `<baseURL>/rpc` with a JSON envelope.
  public static func http(baseURL: URL, session: URLSession = .shared) -> PumpkinPatchClient {
    PumpkinPatchClient(
      transport: HTTPTransport(endpoint: baseURL.appending(path: "rpc"), session: session),
      wireLog: nil)
  }

  /// Calls `patch.availablePumpkins` on the server.
  public func availablePumpkins() async throws -> [Pumpkin] {
    try await call(.availablePumpkins, params: EmptyParams(), returning: [Pumpkin].self)
  }

  /// Calls `thanks.send`; the server validates the note with `NoteRules`.
  public func send(_ note: ThankYouNote) async throws -> DeliveryReceipt {
    try await call(.sendThanks, params: note, returning: DeliveryReceipt.self)
  }

  private func call<P: Encodable, R: Decodable>(
    _ method: RPCMethod, params: P, returning: R.Type
  ) async throws -> R {
    let request = try RPCRequest(method: method, params: params)
    let requestData = try JSONEncoder.rpc.encode(request)
    wireLog?("→ " + String(decoding: requestData, as: UTF8.self))

    let responseData = try await transport.roundTrip(requestData)
    wireLog?("← " + String(decoding: responseData, as: UTF8.self))

    let response = try JSONDecoder.rpc.decode(RPCResponse.self, from: responseData)
    guard response.id == request.id else { throw PumpkinRPCError.mismatchedResponse }
    if let error = response.error { throw PumpkinRPCError.server(error) }
    guard let result = response.result else { throw PumpkinRPCError.emptyResult }
    return try JSONDecoder.rpc.decode(R.self, from: result)
  }
}

/// Failures the RPC facade can surface to callers.
public enum PumpkinRPCError: Error, Equatable, LocalizedError {
  case server(String)
  case mismatchedResponse
  case emptyResult
  case badStatus(Int)

  /// User-presentable description of the failure.
  public var errorDescription: String? {
    switch self {
    case .server(let message): "Pumpkin patch said: \(message)"
    case .mismatchedResponse: "Response didn't match the request."
    case .emptyResult: "The server sent an empty result."
    case .badStatus(let code): "HTTP status \(code)."
    }
  }
}
