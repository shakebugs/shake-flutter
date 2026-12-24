// swift-tools-version: 5.9
import PackageDescription
import Foundation

let url: String = ProcessInfo.processInfo.environment["IOS_SHAKE_SPM_URL"]!
let packageName: String = ProcessInfo.processInfo.environment["IOS_SHAKE_SPM_PACKAGE"]!

let shakeDependency: Package.Dependency = url.contains("staging")
    // The -rc.0 lower bound lets SwiftPM pick release candidates, so this resolves to the newest one.
    ? .package(url: url, .upToNextMinor(from: "18.2.0-rc.0"))
    : .package(url: url, .upToNextMinor(from: "18.2.0"))

let package = Package(
    name: "shake_flutter",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "shake-flutter", targets: ["shake_flutter"])
    ],
    dependencies: [
        shakeDependency,
    ],
    targets: [
        .target(
            name: "shake_flutter",
            dependencies: [
                .product(name: "Shake", package: packageName),
            ],
            cSettings: [
                .headerSearchPath("include/shake_flutter")
            ]
        )
    ]
)
