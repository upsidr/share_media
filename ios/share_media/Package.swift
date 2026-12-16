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
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
    ],
    targets: [
        .target(
            name: "share_media",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
            ],
            // Built into the app extension via the share_media_extension pod.
            exclude: ["BaseShareViewController.swift"],
            resources: [
                .process("Resources"),
            ]
        ),
    ]
)
