// swift-tools-version: 6.0
//
//  Package.swift
//  FinAI
//
//  Created by Tommy on 12.12.26.
//

import PackageDescription

// Share the app's domain sources with a simulator-free test runner.
let package = Package(
    name: "FinAIDomain",
    platforms: [.macOS("26.0")],
    targets: [
        .target(name: "FinAI", path: "FinAI/Domain"),
        .testTarget(
            name: "FinAIDomainTests",
            dependencies: ["FinAI"],
            path: "FinAITests",
            exclude: ["Features", "Infrastructure", "Resources", "Support/LegacyTransactionSchema.swift"],
            sources: ["Domain", "Support"]
        )
    ]
)
