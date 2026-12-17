# MKRxMJRefresh

MJRefresh 的 RxSwift 事件与双向状态绑定。支持 iOS 16 及以上，Swift Package 使用 Swift 工具链 6.2 及以上。

## 集成

依赖 MJRefresh、RxSwift、RxCocoa。若应用直接 import 这些模块，也要将对应产品链接到应用 target。

### Swift Package Manager

在 Xcode 的 Add Package Dependencies 中输入 `https://github.com/Fushanshui-j/MKRxMJRefresh.git`，选择分支 `master`，将 `MKRxMJRefresh` 添加到 App Target。手写 Package.swift 时，分别加入以下两项。

```swift
// Package.dependencies
.package(url: "https://github.com/Fushanshui-j/MKRxMJRefresh.git", branch: "master")

// target.dependencies
.product(name: "MKRxMJRefresh", package: "MKRxMJRefresh")
```

### CocoaPods

```ruby
pod 'MKRxMJRefresh', :git => 'https://github.com/Fushanshui-j/MKRxMJRefresh.git', :branch => 'master'
```

执行 `pod install` 后打开工作区。两种方式任选其一。

### Xcode 27.2 提示第三方 Pod 的部署版本过低

如果依赖仍声明 iOS 9 或 12，单独修改应用 target 不会更新 Pods 工程。在最低支持 iOS 16 的应用里，将以下内容放在 Podfile 的 target 块外，随后再次执行 `pod install`。已有 post_install 时只合并循环，保留原有设置。

```ruby
post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      key = 'IPHONEOS_DEPLOYMENT_TARGET'
      current = config.build_settings[key]
      if current && current.to_f > 0 && current.to_f < 16
        config.build_settings[key] = '16.0'
      end
    end
  end
end
```

此配置跳过继承的版本和版本不低于 16 的 target。使用 Swift Package Manager 时无需这一步。

## 运行示例

将 [Example/MKExample.swift](Example/MKExample.swift) 加入已有 UIKit 示例应用的 target。在 SceneDelegate 已创建 window 后、调用 makeKeyAndVisible() 前设置根控制器。

```swift
window?.rootViewController = MKRxMJRefreshExample()
```

先下拉刷新并查看控制台。滚到底部上拉两次，行数从 30 增至 45、60，最后显示没有更多数据。再次下拉应恢复 30 行并允许继续上拉。

## 区分事件与状态

```swift
import MJRefresh
import RxCocoa
import RxSwift
import MKRxMJRefresh

@MainActor
func connect(_ header: MJRefreshHeader, bag: DisposeBag) {
    header.rx.state.subscribe(onNext: { print($0.rawValue) }).disposed(by: bag)
    header.rx.refreshing.subscribe(onNext: { [weak header] in
        // 演示立即结束。真实请求应在成功或失败回调中结束。
        header?.endRefreshing()
    }).disposed(by: bag)
}
```

先把 header 或 footer 安装到 UIScrollView，再绑定。页面持有 DisposeBag，复用时释放旧订阅。

| 接口 | 读取 | 写入 |
| --- | --- | --- |
| rx.state | 当前值及后续变化 | refreshing 开始，idle 结束或重置，noMoreData 仅用于尾部 |
| rx.refreshing | 进入 refreshing 时发送一次，不重放初始值 | 只读 |
| rx.isRefreshing | refreshing 和 willRefresh 均为 true | true 开始，false 结束 |
| footer.rx.noMoreData | 是否已耗尽 | true 标记耗尽，false 重置已耗尽状态 |

```swift
// 放在控制器内，loading、exhausted 是 Observable<Bool>
loading.bind(to: header.rx.isRefreshing).disposed(by: bag)
exhausted.bind(to: footer.rx.noMoreData).disposed(by: bag)
```

在主线程建立订阅并操作控件。实现通过 KVO 观察 state，保留已有 target 与 refreshingBlock。多个订阅可以同时观察，但只有一个地方负责发起网络请求，避免重复加载。pulling 和 willRefresh 由控件管理。

下拉成功并重置分页时清除尾部耗尽状态。下拉失败只结束 header，保留旧分页状态。上拉成功且还有下一页时调用 endRefreshing()，末页调用 endRefreshingWithNoMoreData()。写入 noMoreData=false 不会结束正在进行的加载。

## 一次请求只触发一次

在 [完整示例](Example/MKExample.swift) 中，`header.rx.state` 只打印日志，`header.rx.refreshing` 才调用加载方法。若已经在 `refreshingBlock` 中请求数据，就不要再订阅 `refreshing` 发起同一请求。程序调用 `beginRefreshing()` 也会进入这条事件链。

### 将请求结果写回控件

```swift
import MJRefresh
import RxCocoa
import RxSwift
import MKRxMJRefresh

@MainActor
func bindPagination(_ footer: MJRefreshFooter, exhausted: Observable<Bool>, bag: DisposeBag) {
    exhausted.distinctUntilChanged()
        .observe(on: MainScheduler.instance)
        .bind(to: footer.rx.noMoreData)
        .disposed(by: bag)
}
```

| 场景 | 完成请求后的操作 |
| --- | --- |
| 重试第一页且有后续页 | 重置 footer，再结束 header |
| 第一页已是最后一页 | 标记尾部耗尽，再结束 header |
| 上拉失败 | 结束 footer，保留页码以便重试 |
| 切换筛选条件 | 丢弃旧请求的迟到结果，以新第一页决定尾部状态 |

日志里出现多次相同请求时，检查绑定代码是否每次 viewDidAppear 都追加订阅。通常只需在 viewDidLoad 绑定一次。若确实更换了控件，先替换专用 DisposeBag，再绑定新控件。
