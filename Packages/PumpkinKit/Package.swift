// swift-tools-version: 6.0
import PackageDescription

// Layers, and which way the arrows point:
//
//   App (UI)  ──▶  PumpkinDomain  ◀──  PumpkinStorage
//                       ▲
//                       └────────────  PumpkinRPC
//
// The domain depends on nothing. Storage and RPC implement the domain's
// protocols and expose ONE public facade each. Everything else is `internal`,
// so the compiler enforces the boundary.
//
// Feature modules: ThanksHistoryInterface (contract) ◀── ThanksHistory (implementation).
// The app's screens import only the interface; AppContainer wires the implementation.
let package = Package(
  name: "PumpkinKit",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "PumpkinDomain", targets: ["PumpkinDomain"]),
    .library(name: "PumpkinStorage", targets: ["PumpkinStorage"]),
    .library(name: "PumpkinRPC", targets: ["PumpkinRPC"]),
    // A feature module split into interface + implementation.
    .library(name: "ThanksHistoryInterface", targets: ["ThanksHistoryInterface"]),
    .library(name: "ThanksHistory", targets: ["ThanksHistory"]),
  ],
  targets: [
    .target(name: "PumpkinDomain"),
    .target(name: "PumpkinStorage", dependencies: ["PumpkinDomain"]),
    .target(name: "PumpkinRPC", dependencies: ["PumpkinDomain"]),
    .target(name: "ThanksHistoryInterface"),
    .target(name: "ThanksHistory", dependencies: ["ThanksHistoryInterface", "PumpkinDomain"]),
    .testTarget(
      name: "PumpkinKitTests",
      dependencies: ["PumpkinDomain", "PumpkinStorage", "PumpkinRPC"]
    ),
    .testTarget(
      name: "ThanksHistoryTests",
      dependencies: ["ThanksHistory", "PumpkinDomain"]
    ),
  ]
)
