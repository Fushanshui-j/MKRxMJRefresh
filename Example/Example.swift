import MJRefresh
import RxSwift
import RxCocoa
import MKRxMJRefresh
import UIKit

@main
final class MKAppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = MKSceneDelegate.self
        return configuration
    }
}

final class MKSceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UINavigationController(rootViewController: MKRxMJRefreshExample())
        window.tintColor = .systemIndigo
        window.makeKeyAndVisible()
        self.window = window
    }
}

// MARK: - MKRxMJRefresh 使用示例

final class MKRxMJRefreshExample: UITableViewController {
    private let bag = DisposeBag()
    private let header = MJRefreshNormalHeader()
    private let footer = MJRefreshBackNormalFooter()
    private var loading = false
    private var rows = 30

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.view.backgroundColor = .systemBackground
        edgesForExtendedLayout = []
        title = "阅读清单"
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "刷新", primaryAction: UIAction { [weak self] _ in
            self?.header.beginRefreshing()
        })
        footer.setTitle("已经读到最后一页", for: .noMoreData)
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        tableView.mj_header = header
        tableView.mj_footer = footer
        header.rx.state.subscribe(onNext: { print("header", $0.rawValue) }).disposed(by: bag)
        header.rx.refreshing.subscribe(onNext: { [weak self] in self?.load(reset: true) }).disposed(by: bag)
        footer.rx.refreshing.subscribe(onNext: { [weak self] in self?.load(reset: false) }).disposed(by: bag)
    }

    private func load(reset: Bool) {
        guard !loading else {
            if reset { header.endRefreshing() } else { footer.endRefreshing() }
            return
        }
        loading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self else { return }
            loading = false
            rows = reset ? 30 : rows + 15
            tableView.reloadData()
            if reset {
                footer.resetNoMoreData()
                header.endRefreshing()
            } else if rows >= 60 {
                footer.endRefreshingWithNoMoreData()
            } else {
                footer.endRefreshing()
            }
        }
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.image = UIImage(systemName: "book.closed")
        content.secondaryText = "第 \(1 + max(0, indexPath.row - 15) / 15) 页 · 共 \(rows) 条"
        content.text = "第 \(indexPath.row + 1) 行"
        cell.contentConfiguration = content
        return cell
    }
}
