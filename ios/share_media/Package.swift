// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "share_media",
    platforms: [
        .iOS("16.0"),
    ],
    products: [
        .library(name: "share-media", targets: ["share_media"]),
        // Linked into the Share Extension target. It does not depend on Flutter.
        .library(name: "share-media-extension", targets: ["share_media_extension"]),
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
    ],
    targets: [
        .target(
            name: "share_media",
            dependencies: [
                "share_media_extension",
                .product(name: "FlutterFramework", package: "FlutterFramework"),
            ],
            resources: [
                .process("Resources"),
            ]
        ),
        .target(
            name: "share_media_extension"
        ),
    ]
)
