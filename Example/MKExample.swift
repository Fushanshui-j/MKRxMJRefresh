import UIKit
import MJRefresh
import RxSwift
import RxCocoa
import MKRxMJRefresh

final class MKRxMJRefreshExample: UITableViewController {
    private let bag = DisposeBag()
    private let header = MJRefreshNormalHeader()
    private let footer = MJRefreshBackNormalFooter()
    private var rows = 30

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        tableView.mj_header = header
        tableView.mj_footer = footer
        header.rx.state.subscribe(onNext: { print("header", $0.rawValue) }).disposed(by: bag)
        header.rx.refreshing.subscribe(onNext: { [weak self] in self?.load(reset: true) }).disposed(by: bag)
        footer.rx.refreshing.subscribe(onNext: { [weak self] in self?.load(reset: false) }).disposed(by: bag)
    }

    private func load(reset: Bool) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self else { return }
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
        content.text = "第 \(indexPath.row + 1) 行"
        cell.contentConfiguration = content
        return cell
    }
}
