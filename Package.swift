// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MKRxMJRefresh",
    platforms: [.iOS(.v16)],
    products: [.library(name: "MKRxMJRefresh", targets: ["MKRxMJRefresh"])],
    dependencies: [
        .package(url: "https://github.com/CoderMJLee/MJRefresh.git", from: "3.7.9"),
        .package(url: "https://github.com/ReactiveX/RxSwift.git", from: "6.9.0")
    ],
    targets: [
        .target(name: "MKRxMJRefresh", dependencies: [
            .product(name: "MJRefresh", package: "MJRefresh"),
            .product(name: "RxSwift", package: "RxSwift"),
            .product(name: "RxCocoa", package: "RxSwift")
        ])
    ]
)
