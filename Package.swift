// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "MoYin",
  platforms: [
    .macOS(.v14)
  ],
  products: [
    .executable(name: "MoYin", targets: ["MoYin"])
  ],
  targets: [
    .executableTarget(
      name: "MoYin",
      resources: [
        .process("Resources")
      ]
    )
  ]
)
