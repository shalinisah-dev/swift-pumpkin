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
let package = Package(
    name: "PumpkinKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "PumpkinDomain", targets: ["PumpkinDomain"]),
        .library(name: "PumpkinStorage", targets: ["PumpkinStorage"]),
        .library(name: "PumpkinRPC", targets: ["PumpkinRPC"]),
    ],
    targets: [
        .target(name: "PumpkinDomain"),
        .target(name: "PumpkinStorage", dependencies: ["PumpkinDomain"]),
        .target(name: "PumpkinRPC", dependencies: ["PumpkinDomain"]),
        .testTarget(
            name: "PumpkinKitTests",
            dependencies: ["PumpkinDomain", "PumpkinStorage", "PumpkinRPC"]
        ),
    ]
)
