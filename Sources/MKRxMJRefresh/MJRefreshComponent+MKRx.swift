import MJRefresh
import RxCocoa
import RxSwift

@MainActor
public extension Reactive where Base: MJRefreshComponent {
    /// 订阅时发送当前状态，之后只发送变化值。不会替换原有 target 或 refreshingBlock。
    var state: ControlProperty<MJRefreshState> {
        let values = base.rx.observe(NSNumber.self, #keyPath(MJRefreshComponent.state),
                                     options: [.initial, .new], retainSelf: false)
            .compactMap { $0.flatMap { MJRefreshState(rawValue: $0.intValue) } }
            .distinctUntilChanged()
            .take(until: base.rx.deallocated)
        let sink = Binder(base) { (control, value: MJRefreshState) in
            MainActor.assumeIsolated {
                guard control.state != value else { return }
                switch value {
                case .refreshing: control.beginRefreshing()
                case .idle:
                    if let footer = control as? MJRefreshFooter, footer.state == .noMoreData {
                        footer.resetNoMoreData()
                    } else {
                        control.endRefreshing()
                    }
                case .noMoreData: (control as? MJRefreshFooter)?.endRefreshingWithNoMoreData()
                default: break // pulling 和 willRefresh 由 MJRefresh 管理
                }
            }
        }
        return ControlProperty(values: values, valueSink: sink)
    }

    /// 只在进入刷新状态时发送事件，订阅时不重放正在进行的请求。
    var refreshing: ControlEvent<Void> {
        ControlEvent(events: state.changed.filter { $0 == .refreshing }.map { _ in () })
    }

    var isRefreshing: ControlProperty<Bool> {
        let values = state.map { $0 == .refreshing || $0 == .willRefresh }.distinctUntilChanged()
        let sink = Binder(base) { (control, active: Bool) in
            MainActor.assumeIsolated {
                guard active != control.isRefreshing else { return }
                if active { control.beginRefreshing() } else { control.endRefreshing() }
            }
        }
        return ControlProperty(values: values, valueSink: sink)
    }
}

@MainActor
public extension Reactive where Base: MJRefreshFooter {
    var noMoreData: ControlProperty<Bool> {
        let sink = Binder(base) { (footer, exhausted: Bool) in
            MainActor.assumeIsolated {
                if exhausted { footer.endRefreshingWithNoMoreData() }
                else if footer.state == .noMoreData { footer.resetNoMoreData() }
            }
        }
        return ControlProperty(values: state.map { $0 == .noMoreData }.distinctUntilChanged(), valueSink: sink)
    }
}
