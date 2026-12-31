// swift-tools-version: 6.2
import Foundation
import PackageDescription

let build = URL(filePath: "\(Context.packageDirectory)/Shared").resolvingSymlinksInPath()
    .deletingLastPathComponent().appending(path: ".build").path
let simpleBle = "\(build)/simpleble/static"
let settings: [SwiftSetting] = [
    .defaultIsolation(MainActor.self), .unsafeFlags(["-I", "\(simpleBle)/include"]),
]

let android = BuildSettingCondition.when(platforms: [.android])
let package = Package(
    name: "EarBudsTray",
    defaultLocalization: "en",
    platforms: [.macOS(.v15), .iOS(.v18)],
    products: [.library(name: "EarBudsTray", type: .dynamic, targets: ["EarBudsTray"])],
    dependencies: [
        .package(url: "https://github.com/skiptools/skip.git", exact: "1.9.29"),
        .package(url: "https://github.com/skiptools/skip-fuse-ui.git", exact: "1.21.1"),
    ],
    targets: [
        .target(
            name: "EarBudsTray",
            dependencies: [.product(name: "SkipFuseUI", package: "skip-fuse-ui")],
            path: "Shared",
            exclude: ["Core/InfoPlist.json"],
            resources: [.copy("Resources")],
            swiftSettings: settings,
            linkerSettings: [.unsafeFlags(["-L\(simpleBle)/lib"], android)]
                + ["simplecble", "simpleble", "android", "log"].map {
                    .linkedLibrary($0, android)
                },
            plugins: [.plugin(name: "skipstone", package: "skip")]
        )
    ]
)
