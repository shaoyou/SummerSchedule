// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "SummerSchedule",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "SummerSchedule", targets: ["SummerSchedule"])
    ],
    targets: [
        .executableTarget(
            name: "SummerSchedule",
            path: "Sources"
        )
    ]
)
