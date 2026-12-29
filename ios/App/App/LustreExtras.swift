import Foundation
import Capacitor
import UIKit
import CoreText
import LocalAuthentication
import UserNotifications
import BackgroundTasks
import HealthKit
import WebKit
import AVFoundation
import Network


enum QuickAction {
    static var pending: String?
    static func fire(_ type: String) { pending = type; deliver() }
    static func deliver(_ attempt: Int = 0) {
        guard let type = pending else { return }
        let id = type.components(separatedBy: ".").last ?? type
        if LustreConfig.webless {
            DispatchQueue.main.async {
                guard let chat = ChatListPlugin.live, chat.table != nil, let home = HomePlugin.live else { retry(attempt); return }
                pending = nil
                switch id {
                case "home": home.openHomeNative()
                case "read": break
                default:
                    chat.switchTo("yan-main")
                }
            }
            return
        }
        DispatchQueue.main.async {
            guard let wv = topWebView() else { retry(attempt); return }
            wv.evaluateJavaScript("window.__quickAction ? (window.__quickAction('\(id)'), true) : false") { res, _ in
                if (res as? Bool) == true { pending = nil } else { retry(attempt) }
            }
        }
    }
    private static func retry(_ attempt: Int) {
        guard attempt < 20 else { pending = nil; return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { deliver(attempt + 1) }
    }
    private static func topWebView() -> WKWebView? {
        for scene in UIApplication.shared.connectedScenes {
            guard let ws = scene as? UIWindowScene else { continue }
            for window in ws.windows {
                var stack: [UIView] = [window]
                while let v = stack.popLast() {
                    if let wv = v as? WKWebView { return wv }
                    stack.append(contentsOf: v.subviews)
                }
            }
        }
        return nil
    }
}


enum LXSheetInk {
    private static func hex(_ v: Int, _ a: CGFloat = 1) -> UIColor {
        UIColor(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: a)
    }
    private static var m: String { RPSpec.moonState }
    static var dark: Bool { m != "day" }
    // 0926 她:白天正文黑,灰蓝小字换纯灰
    static var text: UIColor { m == "day" ? hex(0x000000) : m == "half" ? hex(0xE9E5DC) : UIColor(white: 0.95, alpha: 1) }
    static var icon: UIColor { m == "day" ? hex(0x1D1D1F) : m == "half" ? hex(0xE9E5DC) : UIColor(white: 0.9, alpha: 1) }
    static var soft: UIColor { m == "day" ? hex(0x6E6E73) : m == "half" ? hex(0xA5A198) : UIColor(red: 0.55, green: 0.6, blue: 0.7, alpha: 1) }
    static var faint: UIColor { m == "day" ? hex(0x9A9AA0) : m == "half" ? hex(0x6E6B64) : UIColor(red: 0.47, green: 0.52, blue: 0.61, alpha: 1) }
    static var sep: UIColor { m == "day" ? hex(0x7A8C9E, 0.22) : UIColor(white: 1, alpha: m == "half" ? 0.08 : 0.10) }
    static var chip: UIColor { m == "day" ? UIColor(white: 0, alpha: 0.06) : UIColor(white: 1, alpha: 0.08) }
    static var track: UIColor { m == "day" ? UIColor(white: 0, alpha: 0.08) : UIColor(white: 1, alpha: 0.13) }
    static var tile: UIColor { m == "day" ? hex(0xFFFFFF, 0.9) : m == "half" ? hex(0x262624) : UIColor(red: 0.118, green: 0.118, blue: 0.125, alpha: 1) }
    // 0926 她:白天和月夜同一支浅蓝,只有半月是橙
    static var star: UIColor { m == "half" ? hex(0xD97757) : hex(0xB6D6E8) }
    // 0926 她:白天思考卡、各种底部升起的小卡"厚厚的但是有一种透的感觉,跟深色那种一个参数,但是是白色"
    // → 白天跟月夜同一个厚度 0.62,颜色换纯白(所有用这层底的卡一起变)
    static var tint: UIColor { m == "day" ? hex(0xFFFFFF, 0.62) : m == "half" ? hex(0x191917, 0.62) : UIColor(red: 0.043, green: 0.043, blue: 0.047, alpha: 0.62) }
}

final class LXCompactPickCell: UITableViewCell {
    let chk = UIImageView()
    let top = UILabel()
    let body = UILabel()
    let sep = UIView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        chk.translatesAutoresizingMaskIntoConstraints = false
        chk.setContentHuggingPriority(.required, for: .horizontal)
        chk.setContentCompressionResistancePriority(.required, for: .horizontal)
        let col = UIStackView()
        col.axis = .vertical
        col.spacing = 2
        col.translatesAutoresizingMaskIntoConstraints = false
        top.font = LXBubbleCell.bodyFont().withSize(12.5)
        top.textColor = LXSheetInk.soft
        body.font = LXBubbleCell.bodyFont().withSize(14)
        body.textColor = LXSheetInk.text
        body.numberOfLines = 2
        body.lineBreakMode = .byTruncatingTail
        col.addArrangedSubview(top)
        col.addArrangedSubview(body)
        contentView.addSubview(chk)
        contentView.addSubview(col)
        sep.translatesAutoresizingMaskIntoConstraints = false
        sep.backgroundColor = LXSheetInk.chip
        contentView.addSubview(sep)
        NSLayoutConstraint.activate([
            chk.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            chk.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            chk.widthAnchor.constraint(equalToConstant: 18),
            chk.heightAnchor.constraint(equalToConstant: 18),
            col.leadingAnchor.constraint(equalTo: chk.trailingAnchor, constant: 10),
            col.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            col.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            col.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -8),
            sep.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            sep.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            sep.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            sep.heightAnchor.constraint(equalToConstant: 1),
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

final class LXCompactPickList: NSObject, UITableViewDataSource, UITableViewDelegate {
    struct Item { let id: Int; let head: String; let body: String }
    let items: [Item]
    let rowH: CGFloat = 76
    var picked: Set<Int> = []
    var onChange: (() -> Void)?
    private let chkCfg = UIImage.SymbolConfiguration(pointSize: 15, weight: .regular)

    init(items: [Item]) { self.items = items; super.init() }

    func tableView(_ tv: UITableView, numberOfRowsInSection section: Int) -> Int { items.count }

    func tableView(_ tv: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tv.dequeueReusableCell(withIdentifier: "LXCompactPickCell", for: indexPath) as! LXCompactPickCell
        let it = items[indexPath.row]
        let on = picked.contains(it.id)
        cell.chk.image = UIImage(systemName: on ? "checkmark.circle.fill" : "circle", withConfiguration: chkCfg)
        cell.chk.tintColor = on ? LXSheetInk.star : LXSheetInk.icon
        cell.top.text = it.head
        cell.body.text = it.body
        cell.sep.isHidden = indexPath.row == items.count - 1
        return cell
    }

    func tableView(_ tv: UITableView, didSelectRowAt indexPath: IndexPath) {
        let id = items[indexPath.row].id
        if picked.contains(id) { picked.remove(id) } else { picked.insert(id) }
        tv.reloadRows(at: [indexPath], with: .none)
        onChange?()
    }

    func tableView(_ tv: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { rowH }
}

final class LXCardSheet: UIView {
    static func anthro(_ size: CGFloat, semibold: Bool = false) -> UIFont {
        let base = LXBubbleCell.bodyFont().withSize(size)
        if semibold, let d = base.fontDescriptor.withSymbolicTraits(.traitBold) {
            return UIFont(descriptor: d, size: size)
        }
        return base
    }

    let content = UIStackView()
    private let panel = UIView()
    private let scrim = UIControl()
    private var onDismiss: (() -> Void)?

    /// build:升起之前先把内容放进 content(这样升起的距离按装满后的高度算)
    init(host: UIView, title: String, dim: Bool = true, onDismiss: (() -> Void)? = nil, build: ((LXCardSheet) -> Void)? = nil) {
        super.init(frame: host.bounds)
        self.onDismiss = onDismiss
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scrim.frame = bounds
        scrim.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        // dim=false:不压暗(调气泡玻璃时要看清后面的气泡),点空白照样收
        scrim.backgroundColor = UIColor(white: 0, alpha: dim ? 0.45 : 0)
        scrim.alpha = 0
        scrim.addAction(UIAction { [weak self] _ in self?.dismissSheet() }, for: .touchUpInside)
        addSubview(scrim)
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.backgroundColor = .clear
        panel.layer.cornerRadius = 24
        panel.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        panel.clipsToBounds = true
        let glassFx: UIVisualEffect
        if #available(iOS 26.0, *) { glassFx = UIGlassEffect() }
        else { glassFx = UIBlurEffect(style: LXSheetInk.dark ? .systemThickMaterialDark : .systemThickMaterialLight) }
        let glass = UIVisualEffectView(effect: glassFx)
        glass.overrideUserInterfaceStyle = LXSheetInk.dark ? .dark : .light
        glass.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(glass)
        let tintV = UIView()
        tintV.translatesAutoresizingMaskIntoConstraints = false
        tintV.backgroundColor = LXSheetInk.tint
        panel.addSubview(tintV)
        addSubview(panel)
        NSLayoutConstraint.activate([
            glass.topAnchor.constraint(equalTo: panel.topAnchor), glass.bottomAnchor.constraint(equalTo: panel.bottomAnchor),
            glass.leadingAnchor.constraint(equalTo: panel.leadingAnchor), glass.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            tintV.topAnchor.constraint(equalTo: panel.topAnchor), tintV.bottomAnchor.constraint(equalTo: panel.bottomAnchor),
            tintV.leadingAnchor.constraint(equalTo: panel.leadingAnchor), tintV.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
        ])
        let grab = UIView()
        grab.translatesAutoresizingMaskIntoConstraints = false
        grab.backgroundColor = UIColor(white: 0.55, alpha: 0.6)
        grab.layer.cornerRadius = 2.5
        panel.addSubview(grab)
        let xBtn = UIButton(type: .system)
        xBtn.translatesAutoresizingMaskIntoConstraints = false
        xBtn.backgroundColor = LXSheetInk.chip
        xBtn.layer.cornerRadius = 18
        xBtn.setImage(UIImage(systemName: "xmark",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .medium)), for: .normal)
        xBtn.tintColor = LXSheetInk.icon
        xBtn.addAction(UIAction { [weak self] _ in self?.dismissSheet() }, for: .touchUpInside)
        panel.addSubview(xBtn)
        let titleL = UILabel()
        titleL.translatesAutoresizingMaskIntoConstraints = false
        titleL.text = title
        titleL.font = LXCardSheet.anthro(17, semibold: true)
        titleL.textColor = LXSheetInk.text
        titleL.textAlignment = .center
        panel.addSubview(titleL)
        content.translatesAutoresizingMaskIntoConstraints = false
        content.axis = .vertical
        content.spacing = 10
        panel.addSubview(content)
        NSLayoutConstraint.activate([
            panel.leadingAnchor.constraint(equalTo: leadingAnchor),
            panel.trailingAnchor.constraint(equalTo: trailingAnchor),
            panel.bottomAnchor.constraint(equalTo: bottomAnchor),
            grab.topAnchor.constraint(equalTo: panel.topAnchor, constant: 8),
            grab.centerXAnchor.constraint(equalTo: panel.centerXAnchor),
            grab.widthAnchor.constraint(equalToConstant: 40),
            grab.heightAnchor.constraint(equalToConstant: 5),
            xBtn.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 16),
            xBtn.topAnchor.constraint(equalTo: panel.topAnchor, constant: 26),
            xBtn.widthAnchor.constraint(equalToConstant: 36),
            xBtn.heightAnchor.constraint(equalToConstant: 36),
            titleL.centerYAnchor.constraint(equalTo: xBtn.centerYAnchor),
            titleL.centerXAnchor.constraint(equalTo: panel.centerXAnchor),
            content.topAnchor.constraint(equalTo: xBtn.bottomAnchor, constant: 14),
            content.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -16),
            content.bottomAnchor.constraint(equalTo: panel.safeAreaLayoutGuide.bottomAnchor, constant: -14),
        ])
        build?(self)
        host.window?.endEditing(true)      // 底部小卡升起前先收键盘,不然卡片在键盘后面
        host.addSubview(self)
        layoutIfNeeded()
        panel.transform = CGAffineTransform(translationX: 0, y: panel.bounds.height == 0 ? 500 : panel.bounds.height)
        UIView.animate(withDuration: 0.32, delay: 0, usingSpringWithDamping: 0.86, initialSpringVelocity: 0.6) {
            self.panel.transform = .identity
            self.scrim.alpha = 1
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    func dismissSheet() {
        onDismiss?()
        UIView.animate(withDuration: 0.22, animations: {
            self.panel.transform = CGAffineTransform(translationX: 0, y: self.panel.bounds.height + 40)
            self.scrim.alpha = 0
        }) { _ in self.removeFromSuperview() }
    }

    static func cardBox() -> UIStackView {
        let v = UIStackView()
        v.axis = .vertical
        v.backgroundColor = LXSheetInk.tile
        v.layer.cornerRadius = 18
        v.clipsToBounds = true
        v.isLayoutMarginsRelativeArrangement = true
        v.layoutMargins = .zero
        return v
    }
    static func sep() -> UIView {
        let wrap = UIView()
        let s = UIView()
        s.translatesAutoresizingMaskIntoConstraints = false
        s.backgroundColor = LXSheetInk.chip
        wrap.addSubview(s)
        NSLayoutConstraint.activate([
            wrap.heightAnchor.constraint(equalToConstant: 1),
            s.topAnchor.constraint(equalTo: wrap.topAnchor),
            s.bottomAnchor.constraint(equalTo: wrap.bottomAnchor),
            s.leadingAnchor.constraint(equalTo: wrap.leadingAnchor, constant: 16),
            s.trailingAnchor.constraint(equalTo: wrap.trailingAnchor, constant: -16),
        ])
        return wrap
    }
}


enum LXFakeCall {
    static func make(_ method: String, _ opts: [String: Any]) -> CAPPluginCall {
        CAPPluginCall(callbackId: "lx-native", methodName: method, options: opts,
                      success: { _, _ in }, error: { _ in })
    }
    static func clean(_ call: CAPPluginCall) -> [String: Any] {
        var d: [String: Any] = [:]
        for (k, v) in call.options ?? [:] { if let ks = k as? String { d[ks] = v } }
        guard JSONSerialization.isValidJSONObject(d),
              let data = try? JSONSerialization.data(withJSONObject: d),
              let clean = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return [:] }
        return clean
    }
    static func save(_ call: CAPPluginCall, _ key: String) {
        let d = clean(call)
        guard !d.isEmpty, let data = try? JSONSerialization.data(withJSONObject: d) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
    static func load(_ key: String) -> [String: Any] {
        guard let d = UserDefaults.standard.data(forKey: key),
              let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return [:] }
        return o
    }
}

enum LustreConfig {
    static let origin = "__LX_ORIGIN__"
    static let apiBase = "__LX_ORIGIN__/relay"

    private static var config: [String: Any] = {
        guard let url = Bundle.main.url(forResource: "capacitor.config", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        return obj
    }()

    static var secret: String = {
        if let lx = config["lustre"] as? [String: Any],
           let a = lx["auth"] as? String, !a.isEmpty { return a }
        guard let server = config["server"] as? [String: Any],
              let s = server["url"] as? String,
              let comps = URLComponents(string: s),
              let auth = comps.queryItems?.first(where: { $0.name == "auth" })?.value
        else { return "" }
        return auth
    }()

    static var webless: Bool = {
        guard let server = config["server"] as? [String: Any],
              let s = server["url"] as? String else { return true }
        return s.isEmpty
    }()

    /// 预览路线:"composer"=只拍头像模式输入栏;空/"tour"=原来的整套路线
    static var previewFocus: String = {
        guard let lx = config["lustre"] as? [String: Any] else { return "" }
        return (lx["previewFocus"] as? String) ?? ""
    }()
    /// 只拍一样东西、不许露真数据的预览路线(输入栏 / 样板气泡):首页自检和整套巡游都不跑
    static var previewNarrow: Bool { previewFocus == "composer" || previewFocus == "bubbles" || previewFocus == "coread" || previewFocus == "watch" || previewFocus == "pocket" || previewFocus == "moments" || previewFocus == "radio" || previewFocus == "sys" }

    static var isPreview: Bool = {
        if let lx = config["lustre"] as? [String: Any], lx["preview"] as? Bool == true { return true }
        guard let url = Bundle.main.url(forResource: "capacitor.config", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let server = obj["server"] as? [String: Any],
              let s = server["url"] as? String else { return false }
        return s.contains("nativechat=1")
    }()
}

// ── 手机本地镜像(0828 她的单:"他有关的数据在我手机里实时备份") ──
// 1008 根修(她:"你能不能从根源解决问题"):9-25 以后一趟都没跑完过。旧做法只在 App 开在最前面时下,锁屏、切走就停,
// App 被收掉这趟就白下;整份的文件(relay.db 45MB)每趟从 0 下;日期要整趟全完才改;点了出没出错都不说。现在:
// · 清单在前台拉,要下的一次全排进后台下载会话:锁屏、切走、App 被系统收掉都照下,下完系统把 App 叫起来交货
// · 只往后加的(对话记录)按 16MB 一块排,到一块落一块,按顺序接上;没接上的块留着,下一趟不重下
// · 整份换的一份一个请求:服务器一个请求从头读到尾的是同一个文件,中途换了快照也拼不错
// · 进度和上次没下完的原因写在 Local mirror 那一行(changed 通知);整趟齐了才改 last
final class MirrorSync: NSObject, URLSessionDownloadDelegate {
    static let shared = MirrorSync()
    static let lastKey = "lustre.mirror.last"
    static let sessionId = "lx.mirror.bg"
    static let changed = Notification.Name("lx.mirror.changed")
    private static let jobKey = "lustre.mirror.job"
    private static let errKey = "lustre.mirror.err"
    private static let mtimeKey = "lustre.mirror.mtimes"
    private static let piece: Int64 = 16 * 1024 * 1024
    private static let idChars = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "&+=?#"))
    var bgDone: (() -> Void)?
    private(set) var waitingWiFi = false   // 自动同步因为在用流量、要下的又多,这次没下
    private var fetching = false           // 清单还在路上
    private let queue: OperationQueue = {
        let q = OperationQueue()
        q.maxConcurrentOperationCount = 1   // 账只在这一条队列上记
        return q
    }()
    private lazy var session: URLSession = {
        let c = URLSessionConfiguration.background(withIdentifier: Self.sessionId)
        c.isDiscretionary = false
        c.sessionSendsLaunchEvents = true
        c.httpMaximumConnectionsPerHost = 2
        c.timeoutIntervalForRequest = 120
        c.timeoutIntervalForResource = 3 * 24 * 3600
        return URLSession(configuration: c, delegate: self, delegateQueue: self.queue)
    }()

    /// 这一趟欠着的:每份要下的多大、哪一版、还有几个请求没回来。记在 UserDefaults 里,
    /// 系统把 App 叫起来交货、或者她再打开 App,都接得上
    private struct Owed: Codable { var whole: Bool; var size: Int64; var mtime: Double; var open: Int }
    private struct Job: Codable { var started: Double; var files: Int; var owed: [String: Owed] }

    var dir: URL {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Mirror", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    private var chunkDir: URL { dir.appendingPathComponent(".chunks", isDirectory: true) }

    var running: Bool { fetching || loadJob() != nil }

    func status() -> [String: Any] {
        var total: Int64 = 0
        if let en = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: [.fileSizeKey]) {
            for case let u as URL in en {
                let n = (try? u.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
                total += Int64(n)
            }
        }
        var out: [String: Any] = ["bytes": total,
                                  "last": UserDefaults.standard.double(forKey: MirrorSync.lastKey),
                                  "running": running,
                                  "waiting": waitingWiFi]
        if let job = loadJob() {
            var left = 0
            var owed: Int64 = 0
            for (fid, o) in job.owed where !landed(fid, o) {
                left += 1
                owed += o.whole ? o.size : max(0, o.size - bytes(local(fid)))
            }
            out["files"] = job.owed.count
            out["left"] = left
            out["owed"] = owed
        }
        if let e = UserDefaults.standard.string(forKey: MirrorSync.errKey) { out["error"] = e }
        return out
    }

    private func req(_ path: String) -> URLRequest? {
        guard !LustreConfig.secret.isEmpty, let url = URL(string: LustreConfig.apiBase + path) else { return nil }
        var r = URLRequest(url: url, timeoutInterval: 60)
        r.setValue("Bearer " + LustreConfig.secret, forHTTPHeaderField: "Authorization")
        return r
    }

    /// bigOK = false(自动同步碰上流量):这次要下的超过 30MB 就先不下,等 WiFi。
    /// done 在排好队(或者不用下、没排成)时就回,不等下完;下的过程走 changed 通知
    func run(bigOK: Bool = true, progress: @escaping (String) -> Void = { _ in },
             done: @escaping (Bool, String) -> Void = { _, _ in }) {
        session.getAllTasks { tasks in
            self.queue.addOperation {
                if !tasks.isEmpty || self.fetching { done(false, "already running"); return }
                // 上一趟的请求一个都不在了(她划掉 App 时系统会把后台下载撤掉):到手的先接上、结账
                if self.loadJob() != nil { self.settle() }
                guard let mreq = self.req("/app/mirror/manifest") else {
                    self.fail("no config"); done(false, "no config"); return
                }
                self.fetching = true
                self.ping()
                URLSession.shared.dataTask(with: mreq) { data, resp, err in
                    self.queue.addOperation {
                        self.fetching = false
                        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
                        guard code == 200, let data,
                              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                              let files = obj["files"] as? [[String: Any]] else {
                            let why = err != nil ? "server didn't answer" : "server said \(code)"
                            self.fail(why); done(false, why); return
                        }
                        self.plan(files, bigOK: bigOK, progress: progress, done: done)
                    }
                }.resume()
            }
        }
    }

    private func plan(_ files: [[String: Any]], bigOK: Bool,
                      progress: (String) -> Void, done: (Bool, String) -> Void) {
        let fm = FileManager.default
        var owed: [String: Owed] = [:]
        var asks: [(fid: String, from: Int64, len: Int64)] = []   // len 0 = 到文件尾
        var need: Int64 = 0
        for f in files {
            guard let fid = f["id"] as? String, !fid.isEmpty else { continue }
            let size = ((f["size"] as? NSNumber)?.int64Value) ?? 0
            let mtime = ((f["mtime"] as? NSNumber)?.doubleValue) ?? 0
            let u = local(fid)
            try? fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
            if isAppendOnly(fid) {
                splice(fid)
                var have = bytes(u)
                if have > size {   // 服务器那份变短了=换了文件:本地这份和碎块都不认
                    try? fm.removeItem(at: u)
                    for at in pieces(fid).keys { try? fm.removeItem(at: chunk(fid, at)) }
                    have = 0
                }
                if !fm.fileExists(atPath: u.path) { fm.createFile(atPath: u.path, contents: nil) }
                if have == size { continue }
                let held = pieces(fid)   // 上一趟到了、还没接上的块:起点 → 长度
                var at = have, n = 0
                while at < size {
                    if let len = held[at], len > 0 { at += len; continue }
                    let next = held.keys.filter { $0 > at }.min() ?? size
                    let len = min(Self.piece, min(next, size) - at)
                    asks.append((fid, at, len))
                    at += len
                    n += 1
                }
                if n == 0 { splice(fid); continue }   // 缺的全在碎块里,接上就齐
                need += size - have
                owed[fid] = Owed(whole: false, size: size, mtime: mtime, open: n)
            } else {
                if fm.fileExists(atPath: u.path), bytes(u) == size, savedMtime(fid) == mtime { continue }
                if size == 0 {
                    try? fm.removeItem(at: u)
                    fm.createFile(atPath: u.path, contents: nil)
                    setMtime(fid, mtime)
                    continue
                }
                asks.append((fid, 0, 0))
                need += size
                owed[fid] = Owed(whole: true, size: size, mtime: mtime, open: 1)
            }
        }
        if !bigOK && need > Self.bigBytes {
            waitingWiFi = true
            ping(); done(false, "waiting for Wi-Fi"); return
        }
        waitingWiFi = false
        UserDefaults.standard.removeObject(forKey: Self.errKey)
        if owed.isEmpty {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: Self.lastKey)
            ping(); done(true, "up to date"); return
        }
        var tasks: [URLSessionDownloadTask] = []
        for a in asks {
            let id = a.fid.addingPercentEncoding(withAllowedCharacters: Self.idChars) ?? a.fid
            guard var r = req("/app/mirror/file?id=\(id)&from=\(a.from)" + (a.len > 0 ? "&limit=\(a.len)" : "")) else {
                owed[a.fid]?.open -= 1   // 请求都拼不出来:这份这趟不下,结账时算没齐
                continue
            }
            if !bigOK { r.allowsExpensiveNetworkAccess = false; r.allowsConstrainedNetworkAccess = false }
            let t = session.downloadTask(with: r)
            t.taskDescription = "\(a.from)\t\(a.len)\t\(a.fid)"
            tasks.append(t)
        }
        saveJob(Job(started: Date().timeIntervalSince1970, files: files.count, owed: owed))
        if tasks.isEmpty { settle(); done(false, "nothing could be requested"); return }
        tasks.forEach { $0.resume() }
        ping()
        progress("\(owed.count) files to fetch")
        done(true, "\(owed.count) files · \(need / 1024)KB")
    }

    func urlSession(_ session: URLSession, downloadTask t: URLSessionDownloadTask, didFinishDownloadingTo loc: URL) {
        guard let a = parse(t.taskDescription), let o = loadJob()?.owed[a.fid],
              (t.response as? HTTPURLResponse)?.statusCode == 200 else { return }
        let fm = FileManager.default
        let got = bytes(loc)
        if o.whole {
            // 整份:一个请求就是整个文件,长度对得上才换上去
            guard got == o.size else { return }
            let u = local(a.fid)
            let part = u.appendingPathExtension("part")
            try? fm.removeItem(at: part)
            do {
                try fm.moveItem(at: loc, to: part)
                if fm.fileExists(atPath: u.path) { _ = try fm.replaceItemAt(u, withItemAt: part) }
                else { try fm.moveItem(at: part, to: u) }
                setMtime(a.fid, o.mtime)
            } catch {}
        } else {
            guard got == a.len else { return }
            try? fm.createDirectory(at: chunkDir, withIntermediateDirectories: true)
            let c = chunk(a.fid, a.from)
            try? fm.removeItem(at: c)
            if (try? fm.moveItem(at: loc, to: c)) != nil { splice(a.fid) }
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let a = parse(task.taskDescription), var job = loadJob(), var o = job.owed[a.fid] else { return }
        o.open = max(0, o.open - 1)
        job.owed[a.fid] = o
        saveJob(job)
        if job.owed.values.allSatisfy({ $0.open == 0 }) { settle() } else { ping() }
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        DispatchQueue.main.async { self.bgDone?(); self.bgDone = nil }
    }

    /// 开机、被系统叫起来交货时把后台会话接上。上一趟的请求要是全没了(她划掉 App 时系统会撤掉后台下载),
    /// 等交货的事件走完(15 秒)再结账,那一行就不会一直挂着 Syncing
    func wake() {
        let t0 = Date().timeIntervalSince1970
        session.getAllTasks { tasks in
            guard tasks.isEmpty else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
                self.session.getAllTasks { again in
                    guard again.isEmpty else { return }
                    self.queue.addOperation {
                        if let job = self.loadJob(), job.started < t0, !self.fetching { self.settle() }
                    }
                }
            }
        }
    }

    /// 结账:能接的接上,数还差几份。全齐了才改 last;差的下一趟从接到的地方续,碎块留着不重下
    private func settle() {
        guard let job = loadJob() else { return }
        for (fid, o) in job.owed where !o.whole { splice(fid) }
        let short = job.owed.filter { !landed($0.key, $0.value) }.count
        UserDefaults.standard.removeObject(forKey: Self.jobKey)
        if short == 0 {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: Self.lastKey)
            UserDefaults.standard.removeObject(forKey: Self.errKey)
            ping()
        } else {
            fail(short == 1 ? "1 file didn't finish" : "\(short) files didn't finish")
        }
    }

    private func fail(_ why: String) {
        UserDefaults.standard.set(why, forKey: Self.errKey)
        ping()
    }

    private func ping() {
        DispatchQueue.main.async { NotificationCenter.default.post(name: MirrorSync.changed, object: nil) }
    }

    private func loadJob() -> Job? {
        guard let d = UserDefaults.standard.data(forKey: Self.jobKey) else { return nil }
        return try? JSONDecoder().decode(Job.self, from: d)
    }

    private func saveJob(_ j: Job) {
        if let d = try? JSONEncoder().encode(j) { UserDefaults.standard.set(d, forKey: Self.jobKey) }
    }

    private func parse(_ d: String?) -> (from: Int64, len: Int64, fid: String)? {
        guard let p = d?.split(separator: "\t", maxSplits: 2, omittingEmptySubsequences: false), p.count == 3,
              let from = Int64(p[0]), let len = Int64(p[1]) else { return nil }
        return (from, len, String(p[2]))
    }

    private func local(_ fid: String) -> URL {
        let safe = fid.components(separatedBy: "/").filter { $0 != ".." && !$0.isEmpty }.joined(separator: "/")
        return dir.appendingPathComponent(safe)
    }

    private func bytes(_ u: URL) -> Int64 {
        ((try? FileManager.default.attributesOfItem(atPath: u.path))?[.size] as? NSNumber)?.int64Value ?? 0
    }

    private func isAppendOnly(_ fid: String) -> Bool {
        return fid.hasPrefix("transcripts-")
    }

    /// 这一份齐了没有(按磁盘上的实际样子算)
    private func landed(_ fid: String, _ o: Owed) -> Bool {
        let u = local(fid)
        guard FileManager.default.fileExists(atPath: u.path), bytes(u) == o.size else { return false }
        return !o.whole || savedMtime(fid) == o.mtime
    }

    private func chunk(_ fid: String, _ at: Int64) -> URL {
        chunkDir.appendingPathComponent(fid.replacingOccurrences(of: "/", with: "|") + "@\(at)")
    }

    /// 这份文件到了、还没接上的块:起点 → 长度
    private func pieces(_ fid: String) -> [Int64: Int64] {
        let pre = fid.replacingOccurrences(of: "/", with: "|") + "@"
        var out: [Int64: Int64] = [:]
        for name in (try? FileManager.default.contentsOfDirectory(atPath: chunkDir.path)) ?? [] where name.hasPrefix(pre) {
            if let at = Int64(name.dropFirst(pre.count)) { out[at] = bytes(chunkDir.appendingPathComponent(name)) }
        }
        return out
    }

    /// 到手的块按顺序接到正身上:正身多长就找从那儿起的那块,接上删掉,接到接不上为止
    private func splice(_ fid: String) {
        let fm = FileManager.default
        let u = local(fid)
        while true {
            let c = chunk(fid, bytes(u))
            guard fm.fileExists(atPath: c.path) else { return }
            if !fm.fileExists(atPath: u.path) { fm.createFile(atPath: u.path, contents: nil) }
            guard let out = try? FileHandle(forWritingTo: u), let inp = InputStream(url: c) else { return }
            var ok = true
            do {
                try out.seekToEnd()
                inp.open()
                var buf = [UInt8](repeating: 0, count: 512 * 1024)
                while inp.hasBytesAvailable {
                    let n = inp.read(&buf, maxLength: buf.count)
                    if n <= 0 { break }
                    try out.write(contentsOf: Data(bytes: buf, count: n))
                }
            } catch { ok = false }
            inp.close()
            try? out.close()
            guard ok else { return }   // 写不进去(满了)就停,块留着下次再接
            try? fm.removeItem(at: c)
        }
    }

    private func savedMtime(_ fid: String) -> Double {
        let d = UserDefaults.standard.dictionary(forKey: MirrorSync.mtimeKey) as? [String: Double] ?? [:]
        return d[fid] ?? 0
    }

    private func setMtime(_ fid: String, _ v: Double) {
        var d = UserDefaults.standard.dictionary(forKey: MirrorSync.mtimeKey) as? [String: Double] ?? [:]
        d[fid] = v
        UserDefaults.standard.set(d, forKey: MirrorSync.mtimeKey)
    }

    // ── 自动同步(1006 她:"改原生之后也要一直跟着更新啊";1008 她:"不要我每次手动拉才更新")──
    // 9-25 换原生以后没人叫镜像跑了(以前是网页里的 autoMirror 叫),手机那份停了 11 天。规矩照网页版搬:
    // 首拉做过(last≠0,第一次整份下载她自己连 WiFi 点)/ 离上次 ≥30 分钟。
    // 两处会问:App 开着(开满 15 秒问一次,之后每 5 分钟)+ App 没开、系统叫醒它做后台刷新时(BackgroundSync.run)。
    // 以前要开满 90 秒是躲 0920 开面那几秒的内存尖峰;1008 起下载交给系统的后台会话,不在 App 里占内存,不用等那么久。
    // 原生多一道:要下的超过 30MB 又在用流量(蜂窝、热点、低数据模式)就等 WiFi。
    private static let bigBytes: Int64 = 30 * 1024 * 1024
    private var autoTimer: Timer?
    private var lastKick: TimeInterval = 0
    private var onCellular = true          // 网络还没测出来前按流量算
    private let netMon = NWPathMonitor()

    func startAuto() {
        wake()
        netMon.pathUpdateHandler = { [weak self] p in self?.onCellular = p.isExpensive || p.isConstrained }
        netMon.start(queue: .main)
        let nc = NotificationCenter.default
        nc.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.arm(after: 15)
        }
        nc.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.autoTimer?.invalidate()
            self?.autoTimer = nil
        }
        if UIApplication.shared.applicationState == .active { arm(after: 15) }
    }

    private func arm(after s: TimeInterval) {
        autoTimer?.invalidate()
        autoTimer = Timer.scheduledTimer(withTimeInterval: s, repeats: false) { [weak self] _ in self?.autoKick() }
    }

    private func autoKick() {
        autoTimer = nil
        guard UIApplication.shared.applicationState == .active else { return }
        arm(after: 300)
        autoRun()
    }

    /// 到点了就跟一趟。done 在排好队、不用排、或这次不跟时回(后台刷新等它回了才交差)
    func autoRun(_ done: @escaping () -> Void = {}) {
        DispatchQueue.main.async {
            let now = Date().timeIntervalSince1970
            let last = UserDefaults.standard.double(forKey: Self.lastKey)
            guard !LustreConfig.isPreview, last > 0, now - last >= 1800, now - self.lastKick >= 1800 else { done(); return }
            self.lastKick = now
            // 正在下(后台会话里还有请求)run 自己会回 already running;上一趟被撤掉的,run 先结账再重排
            self.run(bigOK: !self.onCellular, progress: { _ in }, done: { [weak self] ok, _ in
                DispatchQueue.main.async {
                    // 没排成(等 WiFi、服务器没回、还在下):别等半小时,下一问再试
                    if !ok { self?.lastKick = 0 }
                    done()
                }
            })
        }
    }
}


final class LockGate {
    static let shared = LockGate()
    static let key = "lustre.lock.on"

    private var cover: UIView?
    private var authing = false

    var enabled: Bool {
        get { false }
        set { UserDefaults.standard.set(newValue, forKey: LockGate.key) }
    }

    private var keyWindow: UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }.first
    }

    func coverNow() {
        guard enabled, cover == nil, let w = keyWindow else { return }
        let v = UIView(frame: w.bounds)
        v.backgroundColor = UIColor(red: 0.07, green: 0.07, blue: 0.07, alpha: 1)
        v.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        let lock = UILabel()
        lock.text = "🔒"
        lock.font = .systemFont(ofSize: 44)
        lock.textAlignment = .center
        lock.frame = v.bounds
        lock.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        v.addSubview(lock)
        w.addSubview(v)
        cover = v
    }

    func unlockIfNeeded() {
        guard enabled else { uncover(); return }
        guard cover != nil, !authing else { return }
        authing = true
        let ctx = LAContext()
        ctx.localizedFallbackTitle = ""
        ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "解锁 Lustre") { ok, _ in
            DispatchQueue.main.async {
                self.authing = false
                if ok { self.uncover() }
            }
        }
    }

    private func uncover() {
        cover?.removeFromSuperview()
        cover = nil
    }
}


final class HealthWatch {
    static let shared = HealthWatch()
    private var started = false
    private let lock = NSLock()
    private var lastUp = Date.distantPast

    private var pending: [HKSampleType] = []

    static let logKey = "lustre.hw.log"
    static func note(_ ev: String, _ detail: String = "") {
        let f = DateFormatter()
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        f.dateFormat = "MM-dd HH:mm:ss"
        var log = UserDefaults.standard.stringArray(forKey: logKey) ?? []
        log.append("\(f.string(from: Date())) \(ev) \(detail)".trimmingCharacters(in: .whitespaces))
        UserDefaults.standard.set(Array(log.suffix(120)), forKey: logKey)
    }
    static func envTag() -> String {
        func tag() -> String {
            let app = UIApplication.shared
            let st: String
            switch app.applicationState {
            case .active: st = "active"
            case .inactive: st = "inactive"
            case .background: st = "bg"
            @unknown default: st = "?"
            }
            return "state=\(st) unlocked=\(app.isProtectedDataAvailable)"
        }
        if Thread.isMainThread { return tag() }
        var s = ""
        DispatchQueue.main.sync { s = tag() }
        return s
    }
    private static func shortId(_ id: String) -> String {
        id.replacingOccurrences(of: "HKQuantityTypeIdentifier", with: "")
            .replacingOccurrences(of: "HKCategoryTypeIdentifier", with: "")
    }

    private let ids = ["HKQuantityTypeIdentifierHeartRate", "HKQuantityTypeIdentifierStepCount",
                       "HKQuantityTypeIdentifierOxygenSaturation", "HKQuantityTypeIdentifierHeartRateVariabilitySDNN",
                       "HKQuantityTypeIdentifierRespiratoryRate", "HKQuantityTypeIdentifierAppleSleepingWristTemperature"]

    func start() {
        guard !started, HKHealthStore.isHealthDataAvailable() else { return }
        started = true
        Self.note("start", Self.envTag())
        let store = BackgroundSync.shared.store
        for id in ids {
            guard let qt = HKObjectType.quantityType(forIdentifier: HKQuantityTypeIdentifier(rawValue: id)) else { continue }
            let q = HKObserverQuery(sampleType: qt, predicate: nil) { [weak self] _, done, err in
                Self.note("fire", "\(Self.shortId(id)) \(Self.envTag()) \(err.map { "err=\($0.localizedDescription)" } ?? "")")
                self?.uploadThrottled { done() }
            }
            store.execute(q)
            enable(qt, id: id)
        }
        // 1023 她 #88696:手表把夜里的睡眠同步进手机那一刻就传,不等她开 App。
        // 跟心率同一批同步进来时,心率那次可能先传走了(睡眠还没落库),所以睡眠不受 90 秒节流,等 3 秒再取
        if let sl = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
            let q = HKObserverQuery(sampleType: sl, predicate: nil) { _, done, err in
                Self.note("fire", "Sleep \(Self.envTag()) \(err.map { "err=\($0.localizedDescription)" } ?? "")")
                DispatchQueue.global().asyncAfter(deadline: .now() + 3) {
                    BackgroundSync.shared.pushHealth { done() }
                }
            }
            store.execute(q)
            enable(sl, id: sl.identifier)
        }
    }

    private func enable(_ qt: HKSampleType, id: String) {
        BackgroundSync.shared.store.enableBackgroundDelivery(for: qt, frequency: .immediate) { [weak self] ok, err in
            Self.note(ok ? "enable+" : "enable-", "\(Self.shortId(id)) \(err?.localizedDescription ?? "")")
            guard !ok, let s = self else { return }
            s.lock.lock()
            if !s.pending.contains(qt) { s.pending.append(qt) }
            s.lock.unlock()
        }
    }

    func retryPending() {
        lock.lock()
        let todo = pending
        pending = []
        lock.unlock()
        guard !todo.isEmpty else { return }
        Self.note("retry", "\(todo.count)项 \(Self.envTag())")
        for qt in todo { enable(qt, id: qt.identifier) }
    }

    private func uploadThrottled(_ done: @escaping () -> Void) {
        lock.lock()
        let go = Date().timeIntervalSince(lastUp) > 90
        if go { lastUp = Date() }
        lock.unlock()
        guard go else { Self.note("skip", "90秒内已传过"); done(); return }
        BackgroundSync.shared.pushHealth { done() }
    }
}

final class BackgroundSync {
    static let shared = BackgroundSync()
    static let taskId = "__LX_BUNDLE__.refresh"
    static let onKey = "lustre.bg.on"
    static let seenKey = "lustre.bg.lastSeenId"
    static let ranKey = "lustre.bg.lastRun"

    let store = HKHealthStore()

    var enabled: Bool {
        get { true }
        set { UserDefaults.standard.set(newValue, forKey: BackgroundSync.onKey) }
    }

    func register() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: BackgroundSync.taskId, using: nil) { task in
            self.handle(task as? BGAppRefreshTask)
        }
    }

    func schedule() {
        guard enabled else { return }
        let req = BGAppRefreshTaskRequest(identifier: BackgroundSync.taskId)
        req.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        try? BGTaskScheduler.shared.submit(req)
    }

    func handle(_ task: BGAppRefreshTask?) {
        schedule()
        guard let task = task else { return }
        // 系统给的时间到了就当场交差,只交一次(到点不交差系统会把 App 杀掉)
        let lock = NSLock()
        var finished = false
        let finish: (Bool) -> Void = { ok in
            lock.lock(); defer { lock.unlock() }
            guard !finished else { return }
            finished = true
            task.setTaskCompleted(success: ok)
        }
        task.expirationHandler = { finish(false) }
        run { finish(true) }
    }

    func run(_ done: @escaping () -> Void) {
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: BackgroundSync.ranKey)
        let group = DispatchGroup()
        group.enter(); checkMessages { group.leave() }
        group.enter(); pushHealth { group.leave() }
        // 1008:App 没开时镜像也跟。这里只拉清单、排队,下载交给系统的后台会话,不占这几十秒
        group.enter(); MirrorSync.shared.autoRun { group.leave() }
        group.notify(queue: .main) { done() }
    }

    private func request(_ path: String, method: String = "GET", body: Data? = nil) -> URLRequest? {
        guard !LustreConfig.secret.isEmpty, let url = URL(string: LustreConfig.apiBase + path) else { return nil }
        var r = URLRequest(url: url, timeoutInterval: 20)
        r.httpMethod = method
        r.setValue("Bearer " + LustreConfig.secret, forHTTPHeaderField: "Authorization")
        if let b = body {
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.httpBody = b
        }
        return r
    }

    func checkMessages(_ done: @escaping () -> Void) {
        let seen = UserDefaults.standard.integer(forKey: BackgroundSync.seenKey)
        guard let req = request("/app/history?since=\(seen)&limit=20") else { done(); return }
        URLSession.shared.dataTask(with: req) { data, _, _ in
            defer { done() }
            guard let data = data,
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let msgs = obj["messages"] as? [[String: Any]] else { return }
            var maxId = seen
            var newest: String?
            var newestSid = ""
            for m in msgs {
                let id = (m["id"] as? Int) ?? 0
                if id > maxId { maxId = id }
                let from = (m["from"] as? String) ?? ""
                let kind = (m["kind"] as? String) ?? ""
                if from != "human" && (kind == "reply" || kind == "user") {
                    let t = (m["text"] as? String) ?? ""
                    if !t.isEmpty {
                        newest = t
                        newestSid = ((m["meta"] as? [String: Any])?["api_session"] as? String) ?? ""
                    }
                }
            }
            guard maxId > seen else { return }
            UserDefaults.standard.set(maxId, forKey: BackgroundSync.seenKey)
            guard seen > 0, let text = newest else { return }
            let fresh = msgs.filter { (($0["from"] as? String) ?? "") != "human" && (($0["id"] as? Int) ?? 0) > seen }.count
            guard !ApnsToken.serverPushOwns else { return }
            self.notify(text, badge: max(1, fresh), session: newestSid)
        }.resume()
    }

    /// 0926 带上是哪一窗:标题按那一窗的备注,thread 跟服务器推送同一套("" 记 main),点开由 LXPushRoute 按 thread 切过去
    func notify(_ text: String, badge: Int = 0, session: String = "") {
        let c = UNMutableNotificationContent()
        c.title = LXNick.of(session: session)
        c.threadIdentifier = session.isEmpty ? "main" : session
        c.body = String(text.prefix(120))
        c.sound = .default
        if badge > 0 { c.badge = NSNumber(value: badge) }
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }

    func pushHealth(_ done: @escaping () -> Void) {
        guard HKHealthStore.isHealthDataAvailable() else { HealthWatch.note("push", "本机无健康数据"); done(); return }
        HealthPlugin.collect(store: store) { snap in
            HealthWatch.note("read", "\(snap.count)项 \(HealthWatch.envTag())")
            guard !snap.isEmpty else { done(); return }
            let log = UserDefaults.standard.stringArray(forKey: HealthWatch.logKey) ?? []
            guard let body = try? JSONSerialization.data(withJSONObject: ["health": snap, "hwlog": log]),
                  let req = self.request("/app/vitals", method: "POST", body: body) else { done(); return }
            HomeNet.send(req) { _, resp in
                if resp == nil { HealthWatch.note("push", "连不上服务器") }
                if resp?.statusCode == 200 {
                    let keep = (UserDefaults.standard.stringArray(forKey: HealthWatch.logKey) ?? []).suffix(5)
                    UserDefaults.standard.set(Array(keep), forKey: HealthWatch.logKey)
                    HealthWatch.shared.retryPending()
                    DispatchQueue.main.async { NotificationCenter.default.post(name: HomeView.vitalsPushed, object: nil) }
                }
                done()
            }
        }
    }
}

enum ImeLine {
    static let key = "imeLineMode"
    /// 0926 她:光标和拼音下划线用顶栏状态字那档色,不再借星芒色
    static var color: UIColor { NativeInputPlugin.caretTint }
    static var mode = UserDefaults.standard.integer(forKey: key)
    private(set) static var installed = false
    static var lastProbe = "(还没打过字)"
    private(set) static var hooked: [String] = []

    static func apply(_ m: Int, on view: UIView?) {
        mode = m
        UserDefaults.standard.set(m, forKey: key)
        if let v = view {
            paint(v, m == 1 ? color : nil)
            if m >= 1 { paintUnderline(v) } else { restore(v) }
        }
    }
    static func paint(_ v: UIView, _ c: UIColor?) {
        v.tintColor = c
        v.subviews.forEach { paint($0, c) }
    }

    static func install() {
        guard !installed, let cls = NSClassFromString("WKContentView") else { return }
        installed = true
        swap(cls, "setAttributedMarkedText:selectedRange:", #selector(NSObject.lx_setAttributedMarkedText(_:selectedRange:)))
        swap(cls, "setMarkedText:selectedRange:", #selector(NSObject.lx_setMarkedText(_:selectedRange:)))
        for name in ["_UITextUnderlineView", "_UITextSelectionRangeView"] {
            guard let c = NSClassFromString(name) else { continue }
            let block: @convention(block) (AnyObject) -> UIColor = { _ in
                ImeLine.mode >= 1 ? ImeLine.color : UIColor(red: 0, green: 0.569, blue: 1, alpha: 1)
            }
            if class_addMethod(c, NSSelectorFromString("tintColor"), imp_implementationWithBlock(block), "@@:") {
                hooked.append(name + ".tintColor")
            } else if let orig = class_getInstanceMethod(c, NSSelectorFromString("tintColor")) {
                method_setImplementation(orig, imp_implementationWithBlock(block))
                hooked.append(name + ".tintColor(替换)")
            }
        }
        if let c = NSClassFromString("_UITextUnderlineView"),
           let m = class_getInstanceMethod(c, #selector(UIView.layoutSubviews)) {
            typealias Lay = @convention(c) (AnyObject, Selector) -> Void
            let sel = #selector(UIView.layoutSubviews)
            let orig = unsafeBitCast(method_getImplementation(m), to: Lay.self)
            let block: @convention(block) (UIView) -> Void = { v in
                orig(v, sel)
                ImeLine.lower(v)
            }
            let imp = imp_implementationWithBlock(block)
            if !class_addMethod(c, sel, imp, method_getTypeEncoding(m)) { method_setImplementation(m, imp) }
            hooked.append("_UITextUnderlineView.layoutSubviews")
        }
    }

    /// 0926 她:打拼音时系统那条下划线划过 g、q 的尾巴。出包时字体里的下划线位置已经往下挪了;
    /// 万一系统不按字体放,这里再兜一次:线的上沿至少落在这一行最低处下面半个点,只往下挪不往上挪
    static func lower(_ host: UIView) {
        var p = host.superview
        var box: LXTextView?
        for _ in 0..<8 where box == nil {
            box = p as? LXTextView
            p = p?.superview
        }
        guard let t = box else { return }
        let was = host.transform.ty
        guard let r = t.markedTextRange else {
            if was != 0 { host.transform = .identity }
            return
        }
        let seg = host.subviews.first { !$0.isHidden && $0.bounds.width > 0 && $0.bounds.height <= 5 }
            ?? (host.bounds.height <= 5 ? host : nil)
        guard let s = seg else { return }
        let top = s.convert(s.bounds, to: t).minY - was
        let need = t.caretRect(for: r.start).maxY + 0.5 - top
        let cap = (t.font?.pointSize ?? 14) * 0.3
        let dy: CGFloat = (need > 0.25 && need < cap) ? need : 0
        if abs(dy - was) > 0.1 { host.transform = CGAffineTransform(translationX: 0, y: dy) }
    }
    static func lowerAll(_ root: UIView, _ depth: Int = 0) {
        guard depth < 7 else { return }
        for v in root.subviews {
            if String(describing: type(of: v)).contains("TextUnderlineView") { lower(v) }
            lowerAll(v, depth + 1)
        }
    }
    private static func swap(_ cls: AnyClass, _ origName: String, _ newSel: Selector) {
        guard let orig = class_getInstanceMethod(cls, NSSelectorFromString(origName)),
              let repl = class_getInstanceMethod(NSObject.self, newSel) else { return }
        hooked.append(origName)
        if class_addMethod(cls, newSel, method_getImplementation(repl), method_getTypeEncoding(repl)),
           let added = class_getInstanceMethod(cls, newSel) {
            method_exchangeImplementations(orig, added)
        } else {
            method_exchangeImplementations(orig, repl)
        }
    }
    static let overlayName = "lx.star"
    static func paintUnderline(_ root: UIView, _ depth: Int = 0) {
        guard depth < 7 else { return }
        for v in root.subviews {
            if String(describing: type(of: v)).contains("TextUnderlineView") { restyle(v) }
            paintUnderline(v, depth + 1)
        }
    }
    private static func restyle(_ host: UIView) {
        host.layer.sublayers?.filter { $0.name == overlayName }.forEach { $0.removeFromSuperlayer() }
        var rects: [CGRect] = []
        if host.subviews.isEmpty {
            if host.bounds.height <= 5, host.bounds.width > 0 {
                host.layer.contents = nil
                rects = [host.bounds]
            }
        } else {
            for sub in host.subviews {
                sub.isHidden = true
                if sub.frame.width > 0 { rects.append(sub.frame) }
            }
        }
        for r in rects {
            let l = CALayer()
            l.name = overlayName
            l.frame = r
            l.backgroundColor = color.cgColor
            l.cornerRadius = min(r.height / 2, 2)
            l.zPosition = 999
            host.layer.addSublayer(l)
        }
    }
    static func restore(_ root: UIView, _ depth: Int = 0) {
        guard depth < 7 else { return }
        for v in root.subviews {
            if String(describing: type(of: v)).contains("TextUnderlineView") {
                v.layer.sublayers?.filter { $0.name == overlayName }.forEach { $0.removeFromSuperlayer() }
                v.subviews.forEach { $0.isHidden = false }
            }
            restore(v, depth + 1)
        }
    }
    static func stainSoon(_ v: NSObject) {
        guard let view = v as? UIView else { return }
        DispatchQueue.main.async { if mode >= 1 { paintUnderline(view) } else { restore(view) } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { if mode >= 1 { paintUnderline(view) } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) { if mode >= 1 { paintUnderline(view) } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            let snap = probeColors(view)
            if !snap.isEmpty { lastProbe = snap }
        }
    }
    static func probeColors(_ root: UIView, _ d: Int = 0) -> String {
        guard d < 7 else { return "" }
        var out: [String] = []
        for v in root.subviews {
            let t = String(describing: type(of: v))
            if t.contains("TextUnderlineView") {
                let mine = (v.layer.sublayers ?? []).filter { $0.name == overlayName }.count
                out.append(String(format: "%@ %.0fx%.0f 子视图=%d 我们的层=%d",
                                  t, v.bounds.width, v.bounds.height, v.subviews.count, mine))
                for sub in v.subviews {
                    out.append(String(format: "  · %@ (%.0f,%.0f %.0fx%.0f) hidden=%@ contents=%@",
                                      String(describing: type(of: sub)),
                                      sub.frame.origin.x, sub.frame.origin.y,
                                      sub.frame.width, sub.frame.height,
                                      sub.isHidden ? "Y" : "N",
                                      sub.layer.contents == nil ? "无" : "有"))
                }
            }
            let deeper = probeColors(v, d + 1)
            if !deeper.isEmpty { out.append(deeper) }
        }
        return out.joined(separator: "\n")
    }

    static func highlighted(_ s: NSAttributedString) -> NSAttributedString {
        let m = NSMutableAttributedString(attributedString: s)
        guard m.length > 0 else { return m }
        let all = NSRange(location: 0, length: m.length)
        m.removeAttribute(.underlineStyle, range: all)
        m.removeAttribute(.underlineColor, range: all)
        let alpha: CGFloat = mode == 1 ? 0.30 : (mode == 2 ? 0.45 : 0.62)
        m.addAttribute(.backgroundColor, value: color.withAlphaComponent(alpha), range: all)
        return m
    }

    static func tinted(_ s: NSAttributedString) -> NSAttributedString {
        let m = NSMutableAttributedString(attributedString: s)
        guard m.length > 0 else { return m }
        let all = NSRange(location: 0, length: m.length)
        m.addAttribute(.underlineColor, value: color, range: all)
        if m.attribute(.underlineStyle, at: 0, effectiveRange: nil) == nil {
            m.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: all)
        }
        return m
    }
}

extension NSObject {
    @objc func lx_setAttributedMarkedText(_ s: NSAttributedString?, selectedRange r: NSRange) {
        let out = (ImeLine.mode >= 1 && s != nil && s!.length > 0) ? ImeLine.highlighted(s!) : s
        self.lx_setAttributedMarkedText(out, selectedRange: r)
    }
    @objc func lx_setMarkedText(_ t: String?, selectedRange r: NSRange) {
        if ImeLine.mode >= 1, let str = t, !str.isEmpty,
           self.responds(to: #selector(NSObject.lx_setAttributedMarkedText(_:selectedRange:))) {
            self.lx_setAttributedMarkedText(ImeLine.highlighted(NSAttributedString(string: str)), selectedRange: r)
            return
        }
        self.lx_setMarkedText(t, selectedRange: r)
    }
}

enum ImeDiag {
    static func report(_ webView: UIView?) -> String {
        var L: [String] = []
        L.append("iOS \(UIDevice.current.systemVersion)  mode=\(ImeLine.mode)  壳=g2")
        L.append("installed=\(ImeLine.installed) hooked=\(ImeLine.hooked.isEmpty ? "无" : ImeLine.hooked.joined(separator: ","))")
        for n in ["WKContentView", "WKApplicationStateTrackingView", "WKWebView"] {
            L.append("类 \(n): \(NSClassFromString(n) == nil ? "找不到" : "在")")
        }
        let setMarked = NSSelectorFromString("setMarkedText:selectedRange:")
        let setAttr = NSSelectorFromString("setAttributedMarkedText:selectedRange:")
        func walk(_ v: UIView, _ d: Int) {
            let t = String(describing: type(of: v))
            var flags: [String] = []
            if v.responds(to: setMarked) { flags.append("setMarkedText") }
            if v.responds(to: setAttr) { flags.append("setAttributedMarkedText") }
            if v.isFirstResponder { flags.append("焦点在此") }
            L.append(String(repeating: "· ", count: d) + t + (flags.isEmpty ? "" : "  ← " + flags.joined(separator: "+")))
            v.subviews.forEach { walk($0, d + 1) }
        }
        if let wv = webView { walk(wv, 0) } else { L.append("拿不到 webView") }
        func hue(_ c: UIColor?) -> String {
            guard let c else { return "nil" }
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            c.getRed(&r, green: &g, blue: &b, alpha: &a)
            return String(format: "#%02X%02X%02X@%.2f", Int(r*255), Int(g*255), Int(b*255), a)
        }
        func probe(_ v: UIView, _ d: Int) {
            guard d < 6 else { return }
            for s in v.subviews {
                let t = String(describing: type(of: s))
                if t.contains("TextUnderline") || t.contains("SelectionRange") || t.contains("MarkedText") {
                    L.append("色 \(t): tint=\(hue(s.tintColor)) bg=\(hue(s.backgroundColor)) layer=\(s.layer.backgroundColor.map { hue(UIColor(cgColor: $0)) } ?? "nil")")
                }
                probe(s, d + 1)
            }
        }
        if let wv = webView { probe(wv, 0) }
        L.append("── 打字那一刻采到的 ──")
        L.append(ImeLine.lastProbe)
        return L.joined(separator: "\n")
    }
}

final class LXShadowView: UIView {
    override func layoutSubviews() {
        super.layoutSubviews()
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: layer.cornerRadius).cgPath
    }
}

@objc(NativeInputPlugin)
public class NativeInputPlugin: CAPPlugin, CAPBridgedPlugin, UITextViewDelegate {
    public let identifier = "NativeInputPlugin"
    public let jsName = "NativeInput"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "enable", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "disable", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "setFrame", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "setStyle", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "setVisible", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "focusInput", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "blurInput", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getText", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "setText", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "clear", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cardEnable", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cardDisable", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cardState", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cardSuspend", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cardHide", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "modelSpec", returnType: CAPPluginReturnPromise)
    ]

    var tv: LXTextView?
    var kbTokens: [NSObjectProtocol] = []

    static weak var live: NativeInputPlugin?

    var card: UIView?
    var cardBlur: UIVisualEffectView?
    var cardHeightC: NSLayoutConstraint?
    var sendBtn: UIButton?
    var plusBtn: UIButton?
    var micBtn: UIButton?
    var modelBtn: UIButton?
    var cardMinH: CGFloat = 96
    var cardMaxH: CGFloat = 220
    var cardTint: UIView?
    var attsRow: UIScrollView?
    var attsStack: UIStackView?
    var attsHC: NSLayoutConstraint?
    var tvTopC: NSLayoutConstraint?
    var attsCount = 0
    var phLabel: UILabel?
    var sendHasText = false
    var modelFgC = UIColor.white
    var effortFgC = UIColor(red: 0.47, green: 0.52, blue: 0.61, alpha: 1)
    var accentC: UIColor?
    var quoteBar: UIView?
    var quoteTextL: UILabel?
    var quoteXBtn: UIButton?
    var quoteHC: NSLayoutConstraint?
    var quoteTopC: NSLayoutConstraint?
    /// 头像样式:引用条底到药丸底(没引用时就是字底到药丸底,一行字在 40 里正中的那个留白)
    var avQuoteBotC: NSLayoutConstraint?
    var quoteIsOn = false
    /// 卡片样式的引用条字色/× 色(调色板 textSoft/textFaint);头像样式玻璃深浅跟主题不同时另配
    var quoteSoftC: UIColor?
    var quoteFaintC: UIColor?
    static let quoteH: CGFloat = 30
    var recorder: AVAudioRecorder?
    var recTimer: Timer?
    var recT0: Date?
    var recURL: URL?
    var recCancelBtn: UIButton?
    var micWC: NSLayoutConstraint?
    var chipFgC = UIColor(white: 0.82, alpha: 1)
    var avFgC = UIColor(white: 0.82, alpha: 1)
    var cardDark = true
    var themeTextC: UIColor?
    var themePhC: UIColor?
    // 0926 头像模式输入栏:左语音圆 / 中间输入药丸 / 右胶囊(星芒+加号)。还是这一张 card,
    // 这些在建卡时一次建好、平时藏着,切样式只动 isHidden 和约束(新建玻璃会闪一帧)
    var avatarOn = false
    var avVoiceG: UIVisualEffectView?
    var avPillG: UIVisualEffectView?
    var avCapG: UIVisualEffectView?
    var avVoiceBtn: UIButton?
    var avModelBtn: UIButton?
    var avPlusBtn: UIButton?
    var avRecDot: UIView?
    var avRecL: UILabel?
    var avPillHC: NSLayoutConstraint?
    var cardLeadC: NSLayoutConstraint?
    var cardTrailC: NSLayoutConstraint?
    var cardMarginX: CGFloat = 10
    var normalCons: [NSLayoutConstraint] = []
    var avatarCons: [NSLayoutConstraint] = []
    var normalPh = "Chat with Claude"
    var modelHasName = false
    var savedShadowHidden = false
    var savedBorderW: CGFloat = 0

    @objc func enable(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            if self.tv == nil {
                let t = LXTextView()
                t.owner = self
                t.delegate = self
                t.backgroundColor = .clear
                t.textColor = UIColor(red: 0xE3/255, green: 0xE2/255, blue: 0xE7/255, alpha: 1)
                t.tintColor = NativeInputPlugin.caretTint
                t.keyboardAppearance = .dark
                t.textContainerInset = UIEdgeInsets(top: 9, left: 0, bottom: 9, right: 0)
                t.textContainer.lineFragmentPadding = 0
                t.showsVerticalScrollIndicator = false
                t.isHidden = true
                self.bridge?.webView?.addSubview(t)
                self.tv = t
                self.hookKeyboard()
            }
            self.applyStyle(call)
            call.resolve(["ok": true])
        }
    }

    @objc func disable(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            self.tv?.resignFirstResponder()
            self.tv?.removeFromSuperview()
            self.tv = nil
            self.card?.removeFromSuperview()
            self.card = nil; self.cardBlur = nil; self.cardShadow = nil; self.cardHeightC = nil
            self.plusBtn = nil; self.micBtn = nil; self.sendBtn = nil; self.modelBtn = nil
            self.cardTint = nil; self.attsRow = nil; self.attsStack = nil
            self.attsHC = nil; self.tvTopC = nil; self.attsCount = 0
            self.phLabel = nil; self.sendHasText = false
            self.teardownCardExtras()
            for tk in self.kbTokens { NotificationCenter.default.removeObserver(tk) }
            self.kbTokens = []
            call.resolve(["ok": true])
        }
    }

    func applyStyle(_ call: CAPPluginCall) {
        guard let t = tv else { return }
        if let hex = call.getString("color"), let c = NativeInputPlugin.color(hex) { themeTextC = c; t.textColor = c }
        // 0926 她:输入框的字跟聊天正文一样大(头像样式 14、普通样式 15,同一支字体连中文回退);光标跟着字高走
        t.font = LXBubbleCell.bubbleFont(avatarOn)
        let padTop = CGFloat(call.getFloat("padTop") ?? 9)
        let padBottom = call.getFloat("padBottom").map { CGFloat($0) } ?? padTop
        let padLeft = CGFloat(call.getFloat("padLeft") ?? 2)
        let padRight = CGFloat(call.getFloat("padRight") ?? 2)
        t.textContainerInset = UIEdgeInsets(top: padTop, left: padLeft,
                                            bottom: padBottom, right: padRight)
        layoutPlaceholder()
        syncAvatarInk()
    }
    @objc func setStyle(_ call: CAPPluginCall) {
        DispatchQueue.main.async { self.applyStyle(call); call.resolve(["ok": true]) }
    }

    @objc func setFrame(_ call: CAPPluginCall) {
        let x = CGFloat(call.getFloat("x") ?? 0), y = CGFloat(call.getFloat("y") ?? 0)
        let w = CGFloat(call.getFloat("width") ?? 0), h = CGFloat(call.getFloat("height") ?? 0)
        DispatchQueue.main.async {
            self.tv?.frame = CGRect(x: x, y: y, width: w, height: h)
            call.resolve(["ok": true])
        }
    }

    @objc func setVisible(_ call: CAPPluginCall) {
        let on = call.getBool("on") ?? true
        DispatchQueue.main.async {
            self.tv?.isHidden = !on
            if !on { self.tv?.resignFirstResponder() }
            call.resolve(["ok": true])
        }
    }

    @objc func focusInput(_ call: CAPPluginCall) {
        DispatchQueue.main.async { self.tv?.becomeFirstResponder(); call.resolve(["ok": true]) }
    }
    @objc func blurInput(_ call: CAPPluginCall) {
        DispatchQueue.main.async { self.tv?.resignFirstResponder(); call.resolve(["ok": true]) }
    }
    @objc func getText(_ call: CAPPluginCall) {
        DispatchQueue.main.async { call.resolve(["text": self.tv?.text ?? ""]) }
    }
    @objc func setText(_ call: CAPPluginCall) {
        let s = call.getString("text") ?? ""
        DispatchQueue.main.async {
            self.tv?.text = s
            self.pushChange()
            self.tv?.layoutIfNeeded()
            self.updateCardHeight()
            call.resolve(["ok": true])
        }
    }
    @objc func clear(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            self.clearText()
            call.resolve(["ok": true])
        }
    }

    func clearText() {
        tv?.text = ""
        pushChange()
        tv?.layoutIfNeeded()
        updateCardHeight()
    }

    func pickInto(_ id: String) {
        let orig = LXOutbox.shared.original
        PickerPlugin.pickNative(id, original: orig) { files in
            LXOutbox.shared.addPicked(files)
        }
    }

    static let cardEnableKey = "lx.card.enable"
    static let cardStateKey = "lx.card.state"

    func cardBootNative() {
        LXUsage.refresh()
        LXSessionsAPI.refresh()
        LXUsage.onLoaded = { [weak self] in self?.refreshModelTitle(); self?.refreshCtxLive() }
        cardEnable(LXFakeCall.make("cardEnable", LXFakeCall.load(NativeInputPlugin.cardEnableKey)))
        var st = LXFakeCall.load(NativeInputPlugin.cardStateKey)
        if (st["ph"] as? String)?.isEmpty != false { st["ph"] = "Chat with Claude" }
        if modelSpecD["models"] == nil { modelSpecD = NativeInputPlugin.nativeModelSpec() }
        if (st["modelName"] as? String)?.isEmpty != false {
            st["modelName"] = modelSpecD["modelName"] ?? ""
            st["modelEffort"] = modelSpecD["effortLabel"] ?? ""
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            self.cardState(LXFakeCall.make("cardState", st))
            // 配色以当前月相的调色板为准:缓存里可能是旧版存的色(0926 月夜发送键从星芒色换成顶栏那档亮蓝)
            if let cd = LXMoonPalette.card[RPSpec.moonState] { self.applyCardTheme(LXFakeCall.make("cardState", cd)) }
        }
    }

    @objc func cardEnable(_ call: CAPPluginCall) {
        LXFakeCall.save(call, NativeInputPlugin.cardEnableKey)
        DispatchQueue.main.async {
            guard #available(iOS 15.0, *),
                  let host = self.bridge?.viewController?.view else {
                call.resolve(["ok": false]); return
            }
            if self.tv == nil {
                let t = LXTextView()
                t.owner = self
                t.delegate = self
                t.backgroundColor = .clear
                // 主题的 color 没到之前(全新安装还没存过主题)先用深色卡的字色,和图标、键盘的默认深色一致
                t.textColor = UIColor(red: 0xE3/255, green: 0xE2/255, blue: 0xE7/255, alpha: 1)
                t.tintColor = NativeInputPlugin.caretTint
                t.keyboardAppearance = .dark
                t.textContainer.lineFragmentPadding = 0
                t.showsVerticalScrollIndicator = false
                self.tv = t
                self.hookKeyboard()
            }
            guard let t = self.tv else { call.resolve(["ok": false]); return }
            t.isHidden = false
            t.isScrollEnabled = true
            let homeOnStage = host.subviews.contains(where: { $0 is HomeView && !$0.isHidden })
            let hidden = (call.getBool("hidden") ?? homeOnStage) || homeOnStage
            self.overlayHidden = hidden
            if self.card != nil {
                if hidden || !self.tvCardConstraints.isEmpty { self.card?.isHidden = hidden }
                self.applyStyle(call); self.applyCardTheme(call)
                self.setAvatarStyle(NativeInputPlugin.avatarWanted())
                call.resolve(["ok": true]); return
            }

            let radius = CGFloat(call.getFloat("radius") ?? 22)
            let marginX = CGFloat(call.getFloat("marginX") ?? 10)
            let gapBottom = CGFloat(call.getFloat("gapBottom") ?? 8)
            self.cardMinH = CGFloat(call.getFloat("minH") ?? 96)
            self.cardMaxH = CGFloat(call.getFloat("maxH") ?? 220)
            self.cardMarginX = marginX
            self.avatarOn = false   // 新卡先按普通样式建,末尾再按头像开关切

            let cardV = UIView()
            cardV.translatesAutoresizingMaskIntoConstraints = false
            cardV.layer.cornerRadius = radius
            cardV.layer.cornerCurve = .continuous
            cardV.clipsToBounds = false
            let shadowV = LXShadowView()
            shadowV.translatesAutoresizingMaskIntoConstraints = false
            shadowV.isUserInteractionEnabled = false
            shadowV.layer.cornerRadius = radius
            shadowV.layer.shadowOffset = CGSize(width: 0, height: 6)
            shadowV.layer.shadowRadius = 9
            cardV.addSubview(shadowV)
            let cardFx: UIVisualEffect
            if #available(iOS 26.0, *) { cardFx = UIGlassEffect() } else { cardFx = UIBlurEffect(style: .systemThickMaterialDark) }
            let blur = UIVisualEffectView(effect: cardFx)
            blur.translatesAutoresizingMaskIntoConstraints = false
            blur.layer.cornerRadius = radius
            blur.layer.cornerCurve = .continuous
            blur.clipsToBounds = true
            if #available(iOS 26.0, *) { blur.cornerConfiguration = .uniformCorners(radius: .fixed(radius)) }
            cardV.addSubview(blur)
            let tint = UIView(); tint.translatesAutoresizingMaskIntoConstraints = false
            tint.layer.cornerRadius = radius
            tint.layer.cornerCurve = .continuous
            tint.clipsToBounds = true
            cardV.addSubview(tint)
            NSLayoutConstraint.activate([
                tint.topAnchor.constraint(equalTo: cardV.topAnchor),
                tint.bottomAnchor.constraint(equalTo: cardV.bottomAnchor),
                tint.leadingAnchor.constraint(equalTo: cardV.leadingAnchor),
                tint.trailingAnchor.constraint(equalTo: cardV.trailingAnchor),
                shadowV.topAnchor.constraint(equalTo: cardV.topAnchor),
                shadowV.bottomAnchor.constraint(equalTo: cardV.bottomAnchor),
                shadowV.leadingAnchor.constraint(equalTo: cardV.leadingAnchor),
                shadowV.trailingAnchor.constraint(equalTo: cardV.trailingAnchor)])
            self.cardTint = tint
            self.cardShadow = shadowV
            if #available(iOS 26.0, *) { cardV.layer.borderWidth = 0 }
            else { cardV.layer.borderWidth = 1 }

            let chip = UIColor(white: 1, alpha: 0.09)
            let mkIcon = { (name: String) -> UIButton in
                let b = UIButton(type: .system)
                b.translatesAutoresizingMaskIntoConstraints = false
                b.setImage(UIImage(systemName: name, withConfiguration:
                    UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)), for: .normal)
                b.tintColor = UIColor(white: 0.82, alpha: 1)
                b.backgroundColor = chip
                b.layer.cornerRadius = 17
                return b
            }
            let plus = mkIcon("plus")
            plus.setImage(NativeInputPlugin.plusIcon(), for: .normal)
            let mic = mkIcon("mic")
            mic.setImage(NativeInputPlugin.micIcon(), for: .normal)

            mic.titleLabel?.font = UIFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
            let recX = UIButton(type: .system)
            recX.translatesAutoresizingMaskIntoConstraints = false
            recX.setImage(UIImage(systemName: "xmark", withConfiguration:
                UIImage.SymbolConfiguration(pointSize: 13, weight: .medium)), for: .normal)
            recX.tintColor = UIColor(white: 0.82, alpha: 1)
            recX.backgroundColor = chip
            recX.layer.cornerRadius = 17
            recX.isHidden = true
            recX.addAction(UIAction { [weak self] _ in self?.recStop(send: false) }, for: .touchUpInside)
            self.recCancelBtn = recX
            let model = UIButton(type: .system)
            model.translatesAutoresizingMaskIntoConstraints = false
            model.titleLabel?.font = UIFont(name: "AnthropicSansWebVariable-TextRegular", size: 13) ?? UIFont.systemFont(ofSize: 13)
            model.backgroundColor = chip
            model.layer.cornerRadius = 17
            // 0925 她说字没上下对称:量她截图,大写字母正中但 p 的下伸把视觉重心往下拖——整体上提 1pt(光学居中)
            model.contentEdgeInsets = UIEdgeInsets(top: 0, left: 13, bottom: 2, right: 13)
            let send = UIButton(type: .system)
            send.translatesAutoresizingMaskIntoConstraints = false
            send.layer.cornerRadius = 17
            send.backgroundColor = UIColor(red: 0xD7/255, green: 0xEA/255, blue: 0xF8/255, alpha: 1)
            send.tintColor = .black

            send.addAction(UIAction { [weak self] _ in
                guard let s = self else { return }
                LXOutbox.shared.send(text: s.tv?.text ?? "")
            }, for: .touchUpInside)
            plus.addAction(UIAction { [weak self] _ in self?.showPlusSheet() }, for: .touchUpInside)
            model.addAction(UIAction { [weak self] _ in self?.showModelSheet() }, for: .touchUpInside)
            mic.addAction(UIAction { [weak self] _ in
                guard let s = self else { return }
                if s.recorder != nil { s.recStop(send: true) } else { s.showMicMiniMenu() }
            }, for: .touchUpInside)
            self.plusBtn = plus; self.micBtn = mic; self.sendBtn = send; self.modelBtn = model

            t.translatesAutoresizingMaskIntoConstraints = false
            t.removeFromSuperview()
            let row = UIScrollView()
            row.translatesAutoresizingMaskIntoConstraints = false
            row.showsHorizontalScrollIndicator = false
            row.isHidden = true
            let stack = UIStackView()
            stack.axis = .horizontal
            stack.spacing = 8
            stack.translatesAutoresizingMaskIntoConstraints = false
            row.addSubview(stack)
            cardV.addSubview(row)
            self.attsRow = row
            self.attsStack = stack
            // 1001 她:引用照微信——挪到打字那行下面,一条窄条一行"名字:内容",右边一个 ×;颜色见 syncQuoteInk
            let qb = UIView()
            qb.translatesAutoresizingMaskIntoConstraints = false
            qb.layer.cornerRadius = NativeInputPlugin.quoteH / 2
            qb.layer.cornerCurve = .continuous
            qb.clipsToBounds = true
            qb.isHidden = true
            let qt = UILabel()
            qt.translatesAutoresizingMaskIntoConstraints = false
            qt.font = UIFont(name: "AnthropicSansWebVariable-TextRegular", size: 12.5) ?? UIFont.systemFont(ofSize: 12.5)
            qt.lineBreakMode = .byTruncatingTail
            let qx = UIButton(type: .system)
            qx.translatesAutoresizingMaskIntoConstraints = false
            qx.setImage(UIImage(systemName: "xmark", withConfiguration:
                UIImage.SymbolConfiguration(pointSize: 11, weight: .medium)), for: .normal)
            qx.addAction(UIAction { [weak self] _ in
                LXOutbox.shared.clearQuote()
            }, for: .touchUpInside)
            qb.addSubview(qt); qb.addSubview(qx)
            cardV.addSubview(qb)
            self.quoteBar = qb
            self.quoteTextL = qt; self.quoteXBtn = qx
            cardV.addSubview(t)
            for b in [plus, model, mic, send, recX] { cardV.addSubview(b) }
            host.addSubview(cardV)
            LXStage.settle(host)
            cardV.isHidden = hidden
            self.card = cardV
            self.cardBlur = blur
            NativeInputPlugin.live = self

            let hC = cardV.heightAnchor.constraint(equalToConstant: self.cardMinH)
            self.cardHeightC = hC
            let rowH = row.heightAnchor.constraint(equalToConstant: 0)
            self.attsHC = rowH
            // 引用条接在字下面(没引用时高 0、贴着字底,等于原来字直接接按钮/药丸底)
            let qbTop = qb.topAnchor.constraint(equalTo: t.bottomAnchor, constant: 0)
            let qbH = qb.heightAnchor.constraint(equalToConstant: 0)
            self.quoteTopC = qbTop; self.quoteHC = qbH
            let micW = mic.widthAnchor.constraint(equalToConstant: 34)
            self.micWC = micW
            // 头像样式要换掉的几条单独拿名字,切样式时整组停用/启用
            let rowTopN = row.topAnchor.constraint(equalTo: cardV.topAnchor, constant: 6)
            let rowLeadN = row.leadingAnchor.constraint(equalTo: cardV.leadingAnchor, constant: 15)
            let rowTrailN = row.trailingAnchor.constraint(equalTo: cardV.trailingAnchor, constant: -15)
            let sendTrailN = send.trailingAnchor.constraint(equalTo: cardV.trailingAnchor, constant: -10)
            let sendYN = send.centerYAnchor.constraint(equalTo: plus.centerYAnchor)
            let recXTrailN = recX.trailingAnchor.constraint(equalTo: mic.leadingAnchor, constant: -8)
            let recXYN = recX.centerYAnchor.constraint(equalTo: plus.centerYAnchor)
            let qbLeadN = qb.leadingAnchor.constraint(equalTo: cardV.leadingAnchor, constant: 15)
            let qbTrailN = qb.trailingAnchor.constraint(equalTo: cardV.trailingAnchor, constant: -15)
            let qbBotN = qb.bottomAnchor.constraint(equalTo: plus.topAnchor, constant: -2)
            self.normalCons = [rowTopN, rowLeadN, rowTrailN, sendTrailN, sendYN, recXTrailN, recXYN, qbLeadN, qbTrailN, qbBotN]
            let cardLead = cardV.leadingAnchor.constraint(equalTo: host.leadingAnchor, constant: marginX)
            let cardTrail = cardV.trailingAnchor.constraint(equalTo: host.trailingAnchor, constant: -marginX)
            self.cardLeadC = cardLead; self.cardTrailC = cardTrail
            NSLayoutConstraint.activate([
                blur.topAnchor.constraint(equalTo: cardV.topAnchor),
                blur.bottomAnchor.constraint(equalTo: cardV.bottomAnchor),
                blur.leadingAnchor.constraint(equalTo: cardV.leadingAnchor),
                blur.trailingAnchor.constraint(equalTo: cardV.trailingAnchor),
                rowTopN,
                rowLeadN,
                rowTrailN,
                rowH,
                stack.topAnchor.constraint(equalTo: row.contentLayoutGuide.topAnchor),
                stack.bottomAnchor.constraint(equalTo: row.contentLayoutGuide.bottomAnchor),
                stack.leadingAnchor.constraint(equalTo: row.contentLayoutGuide.leadingAnchor),
                stack.trailingAnchor.constraint(equalTo: row.contentLayoutGuide.trailingAnchor),
                stack.heightAnchor.constraint(equalTo: row.frameLayoutGuide.heightAnchor),
                cardLead,
                cardTrail,
                cardV.bottomAnchor.constraint(equalTo: host.keyboardLayoutGuide.topAnchor, constant: -gapBottom),
                hC,
                plus.leadingAnchor.constraint(equalTo: cardV.leadingAnchor, constant: 10),
                plus.bottomAnchor.constraint(equalTo: cardV.bottomAnchor, constant: -8),
                plus.widthAnchor.constraint(equalToConstant: 34),
                plus.heightAnchor.constraint(equalToConstant: 34),
                model.leadingAnchor.constraint(equalTo: plus.trailingAnchor, constant: 7),
                model.centerYAnchor.constraint(equalTo: plus.centerYAnchor),
                model.heightAnchor.constraint(equalToConstant: 34),
                sendTrailN,
                sendYN,
                send.widthAnchor.constraint(equalToConstant: 34),
                send.heightAnchor.constraint(equalToConstant: 34),
                mic.trailingAnchor.constraint(equalTo: send.leadingAnchor, constant: -8),
                mic.centerYAnchor.constraint(equalTo: plus.centerYAnchor),
                micW,
                mic.heightAnchor.constraint(equalToConstant: 34),
                recXTrailN,
                recXYN,
                recX.widthAnchor.constraint(equalToConstant: 34),
                recX.heightAnchor.constraint(equalToConstant: 34),
                qbTop,
                qbH,
                qbLeadN,
                qbTrailN,
                qbBotN,
                qt.leadingAnchor.constraint(equalTo: qb.leadingAnchor, constant: 12),
                qt.trailingAnchor.constraint(equalTo: qx.leadingAnchor, constant: -2),
                qt.centerYAnchor.constraint(equalTo: qb.centerYAnchor),
                qx.trailingAnchor.constraint(equalTo: qb.trailingAnchor, constant: -3),
                qx.centerYAnchor.constraint(equalTo: qb.centerYAnchor),
                qx.widthAnchor.constraint(equalToConstant: 26),
                qx.heightAnchor.constraint(equalToConstant: 26)
            ])
            self.buildAvatarPieces(cardV, above: tint, row: row, quote: qb)
            self.tvCardConstraints = self.tvConstraintsInCard(t, cardV)
            NSLayoutConstraint.activate(self.tvCardConstraints)
            self.ensurePlaceholder()
            if let ph = call.getString("ph") { self.normalPh = ph; self.phLabel?.text = ph }
            self.applyStyle(call)
            self.applyCardTheme(call)
            let mn = call.getString("modelName") ?? call.getString("model") ?? ""
            if mn.isEmpty {
                self.refreshModelTitle()
            } else {
                self.setModelTitle(name: mn, effort: call.getString("modelEffort") ?? "")
            }
            self.updateSendIcon()
            self.updateCardHeight()
            self.setAvatarStyle(NativeInputPlugin.avatarWanted())
            call.resolve(["ok": true, "v": 4])
        }
    }

    /// 头像开关:聊天页的 theme 为准;聊天页还没起来时(纯原生)先读存的开关
    static func avatarWanted() -> Bool {
        if let chat = ChatListPlugin.live { return chat.theme.avatars }
        return LustreConfig.webless && UserDefaults.standard.bool(forKey: ChatListPlugin.avatarsKey)
    }

    /// 0926 头像样式的三块玻璃 + 按钮 + 录音红点/计时。只在建卡时建这一次,平时 isHidden。
    /// 量她的参考图(402 宽)1:1:语音圆 40、药丸最矮 40 圆角 20、胶囊 82 宽,间距 8;0926 她:三样都 40 高,底都抬 3
    func buildAvatarPieces(_ cardV: UIView, above tint: UIView, row: UIView, quote qb: UIView) {
        guard let send = sendBtn, let recX = recCancelBtn else { return }
        let mkGlass = { (r: CGFloat) -> UIVisualEffectView in
            let fx: UIVisualEffect
            // 气泡用的是 .clear,这里用另一种 .regular;旧系统照卡片的材质
            if #available(iOS 26.0, *) { fx = UIGlassEffect(style: .regular) } else { fx = UIBlurEffect(style: .systemThickMaterialDark) }
            let g = UIVisualEffectView(effect: fx)
            g.translatesAutoresizingMaskIntoConstraints = false
            g.isUserInteractionEnabled = false
            g.layer.cornerRadius = r
            g.layer.cornerCurve = .continuous
            g.clipsToBounds = true
            if #available(iOS 26.0, *) { g.cornerConfiguration = .uniformCorners(radius: .fixed(r)) } else { g.layer.borderWidth = 1 }
            g.isHidden = true
            cardV.insertSubview(g, aboveSubview: tint)
            return g
        }
        let voiceG = mkGlass(20), pillG = mkGlass(20), capG = mkGlass(20)
        let mkBtn = { (img: UIImage) -> UIButton in
            let b = UIButton(type: .system)
            b.translatesAutoresizingMaskIntoConstraints = false
            b.setImage(img, for: .normal)
            b.tintColor = UIColor(white: 0.82, alpha: 1)
            b.isHidden = true
            cardV.addSubview(b)
            return b
        }
        let voiceB = mkBtn(NativeInputPlugin.voiceIcon())
        let starB = mkBtn(NativeInputPlugin.starIcon())
        let plusB = mkBtn(NativeInputPlugin.ringPlusIcon())
        // 胶囊左右各一半当点击区;图标中心离两头 21.5(半宽 41,往外挪 1)。
        // 0926 她又调顺序:从左到右 [星芒][加号] 胶囊、输入框、语音圆;星芒用星芒色
        starB.contentEdgeInsets = UIEdgeInsets(top: 0, left: 2, bottom: 0, right: 0)
        plusB.contentEdgeInsets = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 2)
        starB.tintColor = NativeInputPlugin.starTint
        voiceB.addAction(UIAction { [weak self] _ in
            guard let s = self else { return }
            if s.recorder != nil { s.recStop(send: true) } else { s.showMicMiniMenu() }
        }, for: .touchUpInside)
        starB.addAction(UIAction { [weak self] _ in self?.showModelSheet() }, for: .touchUpInside)
        plusB.addAction(UIAction { [weak self] _ in self?.showPlusSheet() }, for: .touchUpInside)
        let dot = UIView()
        dot.translatesAutoresizingMaskIntoConstraints = false
        dot.backgroundColor = NativeInputPlugin.starTint
        dot.layer.cornerRadius = 4
        dot.isHidden = true
        let recL = UILabel()
        recL.translatesAutoresizingMaskIntoConstraints = false
        recL.font = UIFont.monospacedDigitSystemFont(ofSize: 15, weight: .regular)
        recL.textColor = UIColor(white: 0.82, alpha: 1)
        recL.isHidden = true
        cardV.addSubview(dot); cardV.addSubview(recL)
        avVoiceG = voiceG; avPillG = pillG; avCapG = capG
        avVoiceBtn = voiceB; avModelBtn = starB; avPlusBtn = plusB
        avRecDot = dot; avRecL = recL
        let pillH = pillG.heightAnchor.constraint(equalToConstant: 40)
        avPillHC = pillH
        let qbBot = pillG.bottomAnchor.constraint(equalTo: qb.bottomAnchor, constant: 0)
        avQuoteBotC = qbBot
        // 这些只管头像样式自己的东西,两种样式下都开着也不冲突
        NSLayoutConstraint.activate([
            voiceG.trailingAnchor.constraint(equalTo: cardV.trailingAnchor),
            voiceG.bottomAnchor.constraint(equalTo: cardV.bottomAnchor, constant: -3),
            voiceG.widthAnchor.constraint(equalToConstant: 40),
            voiceG.heightAnchor.constraint(equalToConstant: 40),
            capG.leadingAnchor.constraint(equalTo: cardV.leadingAnchor),
            capG.bottomAnchor.constraint(equalTo: cardV.bottomAnchor, constant: -3),
            capG.widthAnchor.constraint(equalToConstant: 82),
            capG.heightAnchor.constraint(equalToConstant: 40),
            pillG.leadingAnchor.constraint(equalTo: capG.trailingAnchor, constant: 8),
            pillG.trailingAnchor.constraint(equalTo: voiceG.leadingAnchor, constant: -8),
            pillG.bottomAnchor.constraint(equalTo: cardV.bottomAnchor, constant: -3),
            pillH,
            voiceB.leadingAnchor.constraint(equalTo: voiceG.leadingAnchor),
            voiceB.trailingAnchor.constraint(equalTo: voiceG.trailingAnchor),
            voiceB.topAnchor.constraint(equalTo: voiceG.topAnchor),
            voiceB.bottomAnchor.constraint(equalTo: voiceG.bottomAnchor),
            starB.leadingAnchor.constraint(equalTo: capG.leadingAnchor),
            starB.topAnchor.constraint(equalTo: capG.topAnchor),
            starB.bottomAnchor.constraint(equalTo: capG.bottomAnchor),
            starB.widthAnchor.constraint(equalTo: capG.widthAnchor, multiplier: 0.5),
            plusB.trailingAnchor.constraint(equalTo: capG.trailingAnchor),
            plusB.topAnchor.constraint(equalTo: capG.topAnchor),
            plusB.bottomAnchor.constraint(equalTo: capG.bottomAnchor),
            plusB.widthAnchor.constraint(equalTo: capG.widthAnchor, multiplier: 0.5),
            dot.leadingAnchor.constraint(equalTo: pillG.leadingAnchor, constant: 15),
            dot.centerYAnchor.constraint(equalTo: pillG.bottomAnchor, constant: -20),
            dot.widthAnchor.constraint(equalToConstant: 8),
            dot.heightAnchor.constraint(equalToConstant: 8),
            recL.leadingAnchor.constraint(equalTo: dot.trailingAnchor, constant: 8),
            recL.centerYAnchor.constraint(equalTo: dot.centerYAnchor),
        ])
        // 和 normalCons 一一对应:附件条/引用条进药丸(左右 15),发送键和录音 × 贴药丸右下 3
        avatarCons = [
            row.topAnchor.constraint(equalTo: pillG.topAnchor, constant: 6),
            row.leadingAnchor.constraint(equalTo: pillG.leadingAnchor, constant: 15),
            row.trailingAnchor.constraint(equalTo: pillG.trailingAnchor, constant: -15),
            send.trailingAnchor.constraint(equalTo: pillG.trailingAnchor, constant: -3),
            send.bottomAnchor.constraint(equalTo: pillG.bottomAnchor, constant: -3),
            recX.trailingAnchor.constraint(equalTo: pillG.trailingAnchor, constant: -3),
            recX.bottomAnchor.constraint(equalTo: pillG.bottomAnchor, constant: -3),
            // 引用条在药丸里字的下面;右边跟字一样让出 43,发送键还在右下角,不压着条上的 ×
            qb.leadingAnchor.constraint(equalTo: pillG.leadingAnchor, constant: 15),
            qb.trailingAnchor.constraint(equalTo: pillG.trailingAnchor, constant: -43),
            qbBot,
        ]
    }

    /// 0926 切输入栏样式(头像模式开/关)。同一张 card,只切里面的玻璃、按钮和约束;聊天页不重建
    func setAvatarStyle(_ on: Bool) {
        guard let cardV = card, avPillG != nil, on != avatarOn else { return }
        let rec = recorder != nil
        if rec { recVisual(false, animated: false) }
        avatarOn = on
        tv?.font = LXBubbleCell.bubbleFont(on)
        syncAvatarInk()
        if on {
            savedShadowHidden = cardShadow?.isHidden ?? true
            savedBorderW = cardV.layer.borderWidth
            cardShadow?.isHidden = true
            cardV.layer.borderWidth = 0
        } else {
            cardShadow?.isHidden = savedShadowHidden
            cardV.layer.borderWidth = savedBorderW
        }
        cardBlur?.isHidden = on
        cardTint?.isHidden = on
        plusBtn?.isHidden = on
        micBtn?.isHidden = on
        modelBtn?.isHidden = on || !modelHasName
        let avViews: [UIView?] = [avVoiceG, avPillG, avCapG, avVoiceBtn, avModelBtn, avPlusBtn]
        for v in avViews { v?.isHidden = !on }
        avModelBtn?.tintColor = NativeInputPlugin.starTint
        cardLeadC?.constant = on ? 4.5 : cardMarginX
        cardTrailC?.constant = on ? -4.5 : -cardMarginX
        NSLayoutConstraint.deactivate(on ? normalCons : avatarCons)
        NSLayoutConstraint.activate(on ? avatarCons : normalCons)
        if let t = tv, !tvCardConstraints.isEmpty {
            NSLayoutConstraint.deactivate(tvCardConstraints)
            tvCardConstraints = tvConstraintsInCard(t, cardV)
            NSLayoutConstraint.activate(tvCardConstraints)
        }
        phLabel?.text = on ? "Message" : normalPh
        if on { sendBtn?.setImage(NativeInputPlugin.arrowIcon(size: 20), for: .normal) } else { updateSendIcon() }
        syncAvatarSend(animated: false)
        if rec { recVisual(true, animated: false) }
        // 先按新宽度排一遍,contentSize 才是新宽度下的,再算高
        cardV.superview?.layoutIfNeeded()
        tv?.layoutIfNeeded()
        updateCardHeight()
        layoutPlaceholder()
    }

    /// 头像样式的发送键:有字或有附件才露;只淡它自己 0.15s,不动布局。录音时让位给 ×
    func syncAvatarSend(animated: Bool) {
        guard let b = sendBtn else { return }
        let want: CGFloat = (!avatarOn || (sendHasText && recorder == nil)) ? 1 : 0
        if b.alpha == want { return }
        if animated {
            UIView.animate(withDuration: 0.15, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
                b.alpha = want
            }
        } else {
            b.alpha = want
        }
    }

    /// 预览专用:往输入框里放字/清空。不走 pushChange(不发 textChanged,免得把草稿同步出去)
    func previewComposer(text: String) {
        guard LustreConfig.isPreview, let t = tv else { return }
        t.text = text
        phLabel?.isHidden = !text.isEmpty
        syncSendIcon()
        updateCardHeight()
    }

    func tvConstraintsInCard(_ t: UITextView, _ cardV: UIView) -> [NSLayoutConstraint] {
        if avatarOn, let pill = avPillG {
            // 头像样式:字在药丸里,字左边离药丸 15、右边整段留 43(3 + 发送键 34 + 6),发送键出没字不挪;
            // 上接附件条;下面接引用条,引用条再贴药丸底(没引用时它高 0)。两头的常数由 updateCardHeight 算(一行时在 40 里正中)
            let inset = t.textContainerInset
            let top = t.topAnchor.constraint(equalTo: attsRow?.bottomAnchor ?? pill.topAnchor, constant: 0)
            tvTopC = top
            return [
                top,
                t.leadingAnchor.constraint(equalTo: pill.leadingAnchor, constant: 15 - inset.left),
                t.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -(43 - inset.right))
            ]
        }
        // 卡片样式:附件条 → 字 → 引用条 → 按钮那一排;字底由引用条接着(见卡片里 qbTop / qbBotN)
        let topRef = attsRow?.bottomAnchor ?? cardV.topAnchor
        let top = t.topAnchor.constraint(equalTo: topRef, constant: attsCount > 0 ? 5 : (attsRow == nil ? 6 : 0))
        tvTopC = top
        return [
            top,
            t.leadingAnchor.constraint(equalTo: cardV.leadingAnchor, constant: 15),
            t.trailingAnchor.constraint(equalTo: cardV.trailingAnchor, constant: -15),
        ]
    }

    @objc func cardDisable(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            if let t = self.tv, let web = self.bridge?.webView, self.card != nil {
                t.removeFromSuperview()
                t.translatesAutoresizingMaskIntoConstraints = true
                web.addSubview(t)
            }
            self.card?.removeFromSuperview()
            self.card = nil; self.cardBlur = nil; self.cardShadow = nil; self.cardHeightC = nil
            self.plusBtn = nil; self.micBtn = nil; self.sendBtn = nil; self.modelBtn = nil
            self.cardTint = nil; self.attsRow = nil; self.attsStack = nil
            self.attsHC = nil; self.tvTopC = nil; self.attsCount = 0
            self.phLabel?.removeFromSuperview(); self.phLabel = nil
            self.sendHasText = false
            self.teardownCardExtras()
            call.resolve(["ok": true])
        }
    }

    func teardownCardExtras() {
        if recorder != nil { recStop(send: false) }
        // 头像样式跟着卡片一起拆;录音中拆卡时字框被藏过,放回来
        if avatarOn { avatarOn = false; tv?.isHidden = false }
        avVoiceG = nil; avPillG = nil; avCapG = nil; avVoiceBtn = nil; avModelBtn = nil; avPlusBtn = nil
        avRecDot = nil; avRecL = nil; avPillHC = nil; avQuoteBotC = nil; cardLeadC = nil; cardTrailC = nil
        normalCons = []; avatarCons = []
        quoteBar = nil; quoteTextL = nil; quoteXBtn = nil
        quoteHC = nil; quoteTopC = nil; quoteIsOn = false
        recCancelBtn = nil; micWC = nil
    }

    func setCardHidden(_ on: Bool) {
        DispatchQueue.main.async {
            self.overlayHidden = on
            self.card?.isHidden = on
            self.card?.alpha = 1
        }
    }

    @objc func cardHide(_ call: CAPPluginCall) {
        let on = call.getBool("on") ?? true
        DispatchQueue.main.async {
            self.overlayHidden = on
            self.card?.isHidden = on
            self.card?.alpha = 1
            call.resolve(["ok": true])
        }
    }

    var tvCardConstraints: [NSLayoutConstraint] = []
    var overlayHidden = false
    var cardShadow: LXShadowView?
    private func homeUp() -> Bool {
        (bridge?.viewController?.view?.subviews ?? []).contains { $0 is HomeView && !$0.isHidden }
    }
    @objc func cardSuspend(_ call: CAPPluginCall) {
        let on = call.getBool("on") ?? true
        DispatchQueue.main.async {
            guard let cardV = self.card, let t = self.tv else { call.resolve(["ok": true]); return }
            if on {
                if !cardV.isHidden {
                    cardV.isHidden = true
                    NSLayoutConstraint.deactivate(self.tvCardConstraints)
                    self.tvCardConstraints = []
                    self.tvTopC = nil
                    t.removeFromSuperview()
                    t.translatesAutoresizingMaskIntoConstraints = true
                    self.bridge?.webView?.addSubview(t)
                    self.phLabel?.isHidden = true
                }
            } else {
                if cardV.isHidden {
                    t.removeFromSuperview()
                    t.translatesAutoresizingMaskIntoConstraints = false
                    cardV.addSubview(t)
                    self.tvCardConstraints = self.tvConstraintsInCard(t, cardV)
                    NSLayoutConstraint.activate(self.tvCardConstraints)
                    cardV.isHidden = self.overlayHidden || self.homeUp()
                    self.phLabel?.isHidden = !(t.text ?? "").isEmpty
                    self.updateCardHeight()
                }
            }
            call.resolve(["ok": true])
        }
    }

    @objc func cardState(_ call: CAPPluginCall) {
        LXFakeCall.save(call, NativeInputPlugin.cardStateKey)
        DispatchQueue.main.async {
            if call.getString("bg") != nil || call.getBool("kbDark") != nil { self.applyCardTheme(call) }
            if let name = call.getString("modelName") {
                self.setModelTitle(name: name, effort: call.getString("modelEffort") ?? "")
            } else if let label = call.getString("model") {
                self.setModelTitle(name: label, effort: "")
            }
            self.syncSendIcon()
            if let ph = call.getString("ph") {
                // 这个占位只归普通样式;头像样式固定 "Message"
                self.normalPh = ph
                self.phLabel?.text = self.avatarOn ? "Message" : ph; self.layoutPlaceholder()
            }
            _ = call.getArray("atts")
            _ = call.getBool("quoteOn")
            call.resolve(["ok": true])
        }
    }

    func setQuote(on: Bool, name: String, text: String) {
        quoteIsOn = on
        if on { quoteTextL?.text = name + "：" + text.replacingOccurrences(of: "\n", with: " ") }
        quoteBar?.isHidden = !on
        quoteTopC?.constant = on ? 4 : 0
        quoteHC?.constant = on ? Self.quoteH : 0
        tvTopC?.constant = attsCount > 0 ? 5 : 0
        updateCardHeight()
        card?.superview?.layoutIfNeeded()
    }

    /// 1001 引用条的颜色:底是很薄的一层灰/白,跟它所在那块的深浅走(卡片样式看卡片;头像样式看药丸玻璃,浅壁纸上是浅玻璃)。
    /// 深浅跟主题一致时字用调色板的淡字(白天灰、半月暖灰、月夜灰蓝),不一致时用那块玻璃配的墨
    func syncQuoteInk() {
        let dark = avatarOn ? avGlassDark : cardDark
        quoteBar?.backgroundColor = dark ? UIColor(white: 1, alpha: 0.08) : UIColor(white: 0, alpha: 0.05)
        let swap = dark != cardDark
        let ink = dark ? UIColor.white : Self.lightGlassInk
        quoteTextL?.textColor = (swap ? nil : quoteSoftC) ?? ink.withAlphaComponent(0.6)
        quoteXBtn?.tintColor = (swap ? nil : quoteFaintC) ?? ink.withAlphaComponent(0.45)
    }

    func applyCardTheme(_ call: CAPPluginCall) {
        tv?.tintColor = NativeInputPlugin.caretTint
        if let hex = call.getString("bg"), let c = NativeInputPlugin.color(hex) {
            var a = CGFloat(call.getFloat("bgAlpha") ?? 0.55)
            if #available(iOS 26.0, *) { a = 0 }
            cardTint?.backgroundColor = c.withAlphaComponent(a)
            // 头像样式三块玻璃:旧系统照卡片铺同一层底色(26 上 a=0 就是透明)
            for g in [avVoiceG, avPillG, avCapG] { g?.contentView.backgroundColor = c.withAlphaComponent(a) }
        }
        if let bhex = call.getString("border"), let bc = NativeInputPlugin.color(bhex) {
            card?.layer.borderColor = bc.withAlphaComponent(CGFloat(call.getFloat("borderAlpha") ?? 0.35)).cgColor
            for g in [avVoiceG, avPillG, avCapG] { g?.layer.borderColor = card?.layer.borderColor }
        }
        if let shex = call.getString("sendBg"), let sc = NativeInputPlugin.color(shex) { sendBtn?.backgroundColor = sc }
        if let sfhex = call.getString("sendFg"), let sfc = NativeInputPlugin.color(sfhex) { sendBtn?.tintColor = sfc }
        if let chex = call.getString("color"), let cc = NativeInputPlugin.color(chex) { themeTextC = cc; tv?.textColor = cc }
        if let phex = call.getString("phColor"), let pc = NativeInputPlugin.color(phex) { themePhC = pc; phLabel?.textColor = pc }
        if let mhex = call.getString("modelFg"), let mc = NativeInputPlugin.color(mhex) { modelFgC = mc }
        if let ehex = call.getString("effortFg"), let ec = NativeInputPlugin.color(ehex) { effortFgC = ec }
        if let ahex = call.getString("accent"), let ac = NativeInputPlugin.color(ahex) { accentC = ac }
        // 引用条的底和字在 syncQuoteInk 里定(函数末尾 syncAvatarInk 会走到),这里只记下调色板的淡字
        if let shex = call.getString("textSoft"), let sc = NativeInputPlugin.color(shex) { quoteSoftC = sc }
        if let fhex = call.getString("textFaint"), let fc = NativeInputPlugin.color(fhex) { quoteFaintC = fc }
        if let dark = call.getBool("kbDark") {
            if #available(iOS 26.0, *) {
                cardBlur?.overrideUserInterfaceStyle = dark ? .dark : .light
                if !(cardBlur?.effect is UIGlassEffect) { cardBlur?.effect = UIGlassEffect() }
                cardTint?.backgroundColor = .clear
                card?.layer.borderWidth = 0
                cardShadow?.isHidden = true
            } else {
                cardBlur?.effect = UIBlurEffect(style: dark ? .systemThickMaterialDark : .systemThinMaterialLight)
            }
            cardShadow?.layer.shadowColor = (dark ? UIColor.black : UIColor(red: 35/255, green: 45/255, blue: 55/255, alpha: 1)).cgColor
            cardShadow?.layer.shadowOpacity = dark ? 0.30 : 0.07
            let chip = dark ? UIColor(white: 1, alpha: 0.09) : UIColor(white: 0, alpha: 0.06)
            let fg = dark ? UIColor(white: 0.82, alpha: 1) : UIColor(white: 0.32, alpha: 1)
            chipFgC = fg; cardDark = dark
            for b in [plusBtn, recCancelBtn] { b?.backgroundColor = chip; b?.tintColor = fg }
            if let m = micBtn { m.backgroundColor = chip; if recorder == nil { m.tintColor = fg } }
            modelBtn?.backgroundColor = chip
            // 头像样式三块玻璃和玻璃上的墨在 syncAvatarInk 里按壁纸定(函数末尾统一走一遍);星芒一直是星芒色
            avModelBtn?.tintColor = NativeInputPlugin.starTint
            let want: UIKeyboardAppearance = dark ? .dark : .light
            if let t = tv, t.keyboardAppearance != want {
                t.keyboardAppearance = want
                if t.isFirstResponder { t.reloadInputViews() }
            }
        }
        syncAvatarInk()
    }

    /// 0926 她选 A:头像样式三块玻璃的深浅按壁纸定,不按主题。液态玻璃小块会自己跟着背后翻深浅,大块不翻、只认这里的设定
    /// (WWDC25)——按主题定的话,深色主题配浅壁纸,输入框长到第三行就从浅灰跳成深灰。没设自定义壁纸照主题
    var avGlassDark: Bool { ChatListPlugin.wallLight.map { !$0 } ?? cardDark }
    /// 0930 她:白天小播放条怎么还是深色玻璃——它跟紧挨着的输入框同深浅:头像样式按上面那条,普通样式照主题
    var dockGlassDark: Bool { avatarOn ? avGlassDark : cardDark }
    /// 浅玻璃上的墨:顶栏按钮图案那支深色(白天 hdrBtnFg),输入框和小播放条共用
    static var lightGlassInk: UIColor {
        (LXMoonPalette.chat["day"]?["hdrBtnFg"] as? String).flatMap { color($0) }
            ?? UIColor(red: 0x1D/255, green: 0x1D/255, blue: 0x1F/255, alpha: 1)
    }
    /// 玻璃跟主题不同深浅时(深色主题配浅壁纸、或反过来),框里打的字和占位符换成那块玻璃配的墨:
    /// 浅玻璃=浅壁纸上聊天字那支近黑 + 白天的占位符色;深玻璃=月夜那套。加号、语音的线只看玻璃深浅
    /// (浅玻璃深色、深玻璃白色,见下);录音的 × 不动
    func syncAvatarInk() {
        let gd = avGlassDark
        for g in [avVoiceG, avPillG, avCapG] {
            if #available(iOS 26.0, *) { g?.overrideUserInterfaceStyle = gd ? .dark : .light }
            else { g?.effect = UIBlurEffect(style: gd ? .systemThickMaterialDark : .systemThinMaterialLight) }
        }
        let swap = avatarOn && gd != cardDark
        // 0927 她:加号、语音、录音计时跟顶上三颗统一,只看玻璃深浅——浅玻璃用顶栏按钮图案那支深色(白天 hdrBtnFg),
        // 深玻璃一律白色(她点名要白,不跟顶上的浅蓝/米白)
        let fg = gd ? UIColor.white : Self.lightGlassInk
        avFgC = fg
        avPlusBtn?.tintColor = fg; avRecL?.textColor = fg
        if !(avatarOn && recorder != nil) { avVoiceBtn?.tintColor = fg }
        let text: UIColor? = !swap ? themeTextC : gd ? UIColor(red: 0xE3/255, green: 0xE2/255, blue: 0xE7/255, alpha: 1)
                                                       : UIColor(red: 0x1D/255, green: 0x1D/255, blue: 0x1F/255, alpha: 1)
        let ph: UIColor? = !swap ? themePhC : gd ? UIColor(red: 0x78/255, green: 0x85/255, blue: 0x9B/255, alpha: 1)
                                                   : UIColor(red: 0x9A/255, green: 0x9A/255, blue: 0xA0/255, alpha: 1)
        if let c = text { tv?.textColor = c }
        if let c = ph { phLabel?.textColor = c }
        syncQuoteInk()
        LXVoiceDock.shared?.applyGlass()
    }

    func micDeniedToast() {
        DispatchQueue.main.async {
            LXToast.show("麦克风权限没开：设置→隐私与安全性→麦克风→Lustre", host: self.card?.superview)
        }
    }

    func refreshModelTitle() {
        modelSpecD = NativeInputPlugin.nativeModelSpec()
        setModelTitle(name: (modelSpecD["modelName"] as? String) ?? "",
                      effort: (modelSpecD["effortLabel"] as? String) ?? "")
    }

    func setModelTitle(name: String, effort: String) {
        guard let b = modelBtn else { return }
        modelHasName = !name.isEmpty
        b.isHidden = name.isEmpty || avatarOn   // 头像样式里模型走胶囊的星芒,这个胶囊一直藏着
        let name = NativeInputPlugin.prettyModel(name)
        let f = UIFont(name: "AnthropicSansWebVariable-TextRegular", size: 13) ?? UIFont.systemFont(ofSize: 13)
        let a = NSMutableAttributedString(string: name, attributes: [.font: f, .foregroundColor: modelFgC])
        if !effort.isEmpty {
            a.append(NSAttributedString(string: " " + effort, attributes: [.font: f, .foregroundColor: effortFgC]))
        }
        b.setAttributedTitle(a, for: .normal)
    }

    func updateSendIcon() {
        if avatarOn { syncAvatarSend(animated: true); return }   // 头像样式箭头常驻,只管露不露
        sendBtn?.setImage(sendHasText ? NativeInputPlugin.arrowIcon(size: 20) : NativeInputPlugin.waveIcon(), for: .normal)
    }

    static func arrowIcon(size: CGFloat = 17) -> UIImage {
        let s = size / 24.0
        let r = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        return r.image { ctx in
            let c = ctx.cgContext
            c.setLineCap(.round)
            c.setLineJoin(.round)
            c.setLineWidth(1.7 * s)
            c.setStrokeColor(UIColor.black.cgColor)
            c.move(to: CGPoint(x: 12 * s, y: 20.5 * s))
            c.addLine(to: CGPoint(x: 12 * s, y: 4 * s))
            c.strokePath()
            c.move(to: CGPoint(x: 5 * s, y: 11 * s))
            c.addLine(to: CGPoint(x: 12 * s, y: 4 * s))
            c.addLine(to: CGPoint(x: 19 * s, y: 11 * s))
            c.strokePath()
        }.withRenderingMode(.alwaysTemplate)
    }

    static func waveIcon() -> UIImage {
        let W: CGFloat = 18, H: CGFloat = 18
        let heights: [CGFloat] = [3.8, 8.3, 16.5, 8.3, 3.8]
        let pitch: CGFloat = 3.55, stroke: CGFloat = 1.45
        let r = UIGraphicsImageRenderer(size: CGSize(width: W, height: H))
        return r.image { ctx in
            let c = ctx.cgContext
            c.setLineCap(.round)
            c.setLineWidth(stroke)
            c.setStrokeColor(UIColor.black.cgColor)
            let x0 = (W - pitch * 4) / 2
            for (i, h) in heights.enumerated() {
                let x = x0 + pitch * CGFloat(i)
                c.move(to: CGPoint(x: x, y: (H - h) / 2))
                c.addLine(to: CGPoint(x: x, y: (H + h) / 2))
            }
            c.strokePath()
        }.withRenderingMode(.alwaysTemplate)
    }
    static func plusIcon(size: CGFloat = 20.5) -> UIImage {
        let s = size / 24.0
        let r = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        return r.image { ctx in
            let c = ctx.cgContext
            c.setLineCap(.round)
            c.setLineWidth(1.8 * s)
            c.setStrokeColor(UIColor.black.cgColor)
            c.move(to: CGPoint(x: 12 * s, y: 5 * s)); c.addLine(to: CGPoint(x: 12 * s, y: 19 * s))
            c.move(to: CGPoint(x: 5 * s, y: 12 * s)); c.addLine(to: CGPoint(x: 19 * s, y: 12 * s))
            c.strokePath()
        }.withRenderingMode(.alwaysTemplate)
    }
    static func micIcon(size: CGFloat = 22) -> UIImage {
        let s = size / 24.0
        let r = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        return r.image { _ in
            let p = UIBezierPath()
            p.lineWidth = 1.6 * s
            p.lineCapStyle = .round
            p.lineJoinStyle = .round
            let body = UIBezierPath(roundedRect: CGRect(x: 9 * s, y: 3 * s, width: 6 * s, height: 12 * s), cornerRadius: 3 * s)
            body.lineWidth = 1.6 * s
            UIColor.black.setStroke()
            body.stroke()
            p.addArc(withCenter: CGPoint(x: 12 * s, y: 11 * s), radius: 7 * s,
                     startAngle: .pi, endAngle: 0, clockwise: false)
            p.move(to: CGPoint(x: 12 * s, y: 18 * s))
            p.addLine(to: CGPoint(x: 12 * s, y: 21 * s))
            p.stroke()
        }.withRenderingMode(.alwaysTemplate)
    }

    /// 星芒色:跟聊天页页脚那颗星同一个色(白天和月夜浅蓝,半月橙)
    static var starTint: UIColor { ChatListPlugin.live?.theme.fnStar ?? LXSheetInk.star }
    /// 光标和拼音下划线:顶栏状态字那档亮蓝;0926 她:只有星芒图案用星芒色,白天跟月夜一模一样(#D7EAF8),半月用它自己那档 #A5A198
    static var caretTint: UIColor {
        let m = RPSpec.moonState == "half" ? "half" : "moon"
        return (LXMoonPalette.chat[m]?["pillFg"] as? String).flatMap { NativeInputPlugin.color($0) }
            ?? UIColor(red: 0xD7 / 255, green: 0xEA / 255, blue: 0xF8 / 255, alpha: 1)
    }
    /// 换月相时星芒色跟着换:胶囊里的星芒,录音中的语音圆和点
    func syncStarTint() {
        let c = NativeInputPlugin.starTint
        avModelBtn?.tintColor = c
        avRecDot?.backgroundColor = c
        if avatarOn && recorder != nil { avVoiceBtn?.tintColor = c }
    }

    // 0926 头像样式三颗图标,量她的参考图 1:1:外圈 d26.7,模板图由主题图标墨着色。
    // 线宽原来 1.67;0926 她:加号的横竖比外圈细,外圈和语音的线都用加号那个粗细 → 1.5
    private static let avIconD: CGFloat = 26.7
    private static let avIconW: CGFloat = 1.5
    private static func avRing() {
        let d = avIconD, w = avIconW
        let ring = UIBezierPath(ovalIn: CGRect(x: w / 2, y: w / 2, width: d - w, height: d - w))
        ring.lineWidth = w
        ring.stroke()
    }
    /// 语音:圈里一个实心点(d2.7,在圆心左 4.3),点上两道开口朝右的弧(半径 4.5 / 8.2,±45°,圆头)
    static func voiceIcon() -> UIImage {
        let d = avIconD, w = avIconW
        let r = UIGraphicsImageRenderer(size: CGSize(width: d, height: d))
        return r.image { _ in
            UIColor.black.setStroke(); UIColor.black.setFill()
            avRing()
            let o = CGPoint(x: d / 2 - 4.3, y: d / 2)
            UIBezierPath(ovalIn: CGRect(x: o.x - 1.35, y: o.y - 1.35, width: 2.7, height: 2.7)).fill()
            for rad: CGFloat in [4.5, 8.2] {
                let a = UIBezierPath(arcCenter: o, radius: rad, startAngle: -.pi / 4, endAngle: .pi / 4, clockwise: true)
                a.lineWidth = w
                a.lineCapStyle = .round
                a.stroke()
            }
        }.withRenderingMode(.alwaysTemplate)
    }
    /// 加号:圈 + 两根 13.3×1.5 的横竖条(圆头)
    static func ringPlusIcon() -> UIImage {
        let d = avIconD, c = avIconD / 2, len: CGFloat = 13.3, th: CGFloat = 1.5
        let r = UIGraphicsImageRenderer(size: CGSize(width: d, height: d))
        return r.image { _ in
            UIColor.black.setStroke(); UIColor.black.setFill()
            avRing()
            UIBezierPath(roundedRect: CGRect(x: c - len / 2, y: c - th / 2, width: len, height: th), cornerRadius: th / 2).fill()
            UIBezierPath(roundedRect: CGRect(x: c - th / 2, y: c - len / 2, width: th, height: len), cornerRadius: th / 2).fill()
        }.withRenderingMode(.alwaysTemplate)
    }
    /// 模型:放射星芒 26.7。用页脚那颗星(footstar.png,页脚里本来就是 26 号在用);读不到才自己画 12 道光
    static func starIcon() -> UIImage {
        let d = avIconD, w = avIconW, c = avIconD / 2
        let r = UIGraphicsImageRenderer(size: CGSize(width: d, height: d))
        if let base = LXFootCell.starImg {
            return r.image { _ in base.draw(in: CGRect(x: 0, y: 0, width: d, height: d)) }.withRenderingMode(.alwaysTemplate)
        }
        return r.image { _ in
            let p = UIBezierPath()
            for i in 0..<12 {
                let a = CGFloat(i) * .pi / 6
                p.move(to: CGPoint(x: c, y: c))
                p.addLine(to: CGPoint(x: c + (c - w / 2) * cos(a), y: c + (c - w / 2) * sin(a)))
            }
            p.lineWidth = w
            p.lineCapStyle = .round
            UIColor.black.setStroke()
            p.stroke()
        }.withRenderingMode(.alwaysTemplate)
    }

    func ensurePlaceholder() {
        guard phLabel == nil, let t = tv else { return }
        let l = UILabel()
        l.font = t.font
        l.textColor = LXSheetInk.faint
        l.text = "Chat with Claude"
        t.addSubview(l)
        phLabel = l
        layoutPlaceholder()
    }
    func layoutPlaceholder() {
        guard let t = tv, let l = phLabel else { return }
        // 0926 她:"只有占位符字体变大,正文其他都不变" → 头像样式的 Message 用 16,框里打出来的字还是 14
        l.font = avatarOn ? LXBubbleCell.bodyFont(size: 16) : t.font
        l.sizeToFit()
        var y = t.textContainerInset.top
        // 0926 她:占位符上下留白要视觉上一致。头像样式框一行高时,这一行的行框正好在框的正中,但 "Message" 的墨迹
        // (M 顶到 g 底)比行框中线低约 2pt。按字形实际外框把墨迹中线对到行框中线;打出来的字不动
        // 0926 她:"还是有点靠上,要视觉上绝对对称"——墨迹整框居中时,g 那根细尾巴把整个字往上顶了约 2pt。
        // 改成按字身居中(不算尾巴):预览里拍了三种(小写居中 / 两者平均 / 大写居中),她挑了平均那种:
        // 小写那一截(基线到 x 高)和大写那一截(基线到 M 顶)两个中心取平均,对到行框中线
        if avatarOn, let f = l.font, let tf = t.font, let s = l.text, !s.isEmpty {
            let mid = (f.xHeight + f.capHeight) / 4
            y += tf.lineHeight / 2 - f.ascender + mid   // 行框按打字的字号,字身按占位符的字号
        }
        l.frame.origin = CGPoint(x: t.textContainerInset.left, y: y)
        if card != nil, !cardV_suspended() { l.isHidden = !(t.text ?? "").isEmpty }
    }
    func cardV_suspended() -> Bool { return card?.isHidden ?? true }

    func rebuildAtts(_ atts: [Any]) {
        guard let stack = attsStack, let row = attsRow, let hC = attsHC else { return }
        for v in stack.arrangedSubviews { stack.removeArrangedSubview(v); v.removeFromSuperview() }
        let items = atts.compactMap { $0 as? [String: Any] }
        attsCount = items.count
        for (i, it) in items.enumerated() { stack.addArrangedSubview(makeAttChip(index: i, item: it)) }
        row.isHidden = items.isEmpty
        hC.constant = items.isEmpty ? 0 : 66
        tvTopC?.constant = items.count > 0 ? 5 : 0
        syncSendIcon()
        updateCardHeight()
        card?.superview?.layoutIfNeeded()
    }

    func makeAttChip(index: Int, item: [String: Any]) -> UIView {
        let wrap = UIView()
        wrap.translatesAutoresizingMaskIntoConstraints = false
        wrap.widthAnchor.constraint(equalToConstant: 66).isActive = true

        let thumb = UIView()
        thumb.translatesAutoresizingMaskIntoConstraints = false
        thumb.layer.cornerRadius = 12
        thumb.layer.cornerCurve = .continuous
        thumb.clipsToBounds = true
        thumb.backgroundColor = LXSheetInk.chip
        thumb.layer.borderWidth = 0.7
        thumb.layer.borderColor = LXSheetInk.sep.cgColor
        wrap.addSubview(thumb)

        let kind = (item["kind"] as? String) ?? "file"
        let b64 = (item["thumb"] as? String) ?? ""
        if kind == "image", !b64.isEmpty, let d = Data(base64Encoded: b64), let img = UIImage(data: d) {
            let iv = UIImageView(image: img)
            iv.translatesAutoresizingMaskIntoConstraints = false
            iv.contentMode = .scaleAspectFill
            iv.clipsToBounds = true
            thumb.addSubview(iv)
            NSLayoutConstraint.activate([
                iv.topAnchor.constraint(equalTo: thumb.topAnchor),
                iv.bottomAnchor.constraint(equalTo: thumb.bottomAnchor),
                iv.leadingAnchor.constraint(equalTo: thumb.leadingAnchor),
                iv.trailingAnchor.constraint(equalTo: thumb.trailingAnchor)])
        } else {
            let icon = UIImageView(image: UIImage(systemName: "doc", withConfiguration:
                UIImage.SymbolConfiguration(pointSize: 15, weight: .regular)))
            icon.tintColor = LXSheetInk.icon
            icon.translatesAutoresizingMaskIntoConstraints = false
            let lab = UILabel()
            lab.text = String(((item["name"] as? String) ?? "file").prefix(14))
            lab.font = UIFont(name: "AnthropicSansWebVariable-TextRegular", size: 8.5) ?? UIFont.systemFont(ofSize: 8.5)
            lab.textColor = LXSheetInk.soft
            lab.textAlignment = .center
            lab.numberOfLines = 2
            lab.lineBreakMode = .byCharWrapping
            lab.translatesAutoresizingMaskIntoConstraints = false
            thumb.addSubview(icon); thumb.addSubview(lab)
            NSLayoutConstraint.activate([
                icon.centerXAnchor.constraint(equalTo: thumb.centerXAnchor),
                icon.topAnchor.constraint(equalTo: thumb.topAnchor, constant: 10),
                lab.topAnchor.constraint(equalTo: icon.bottomAnchor, constant: 3),
                lab.leadingAnchor.constraint(equalTo: thumb.leadingAnchor, constant: 3),
                lab.trailingAnchor.constraint(equalTo: thumb.trailingAnchor, constant: -3)])
        }

        let x = UIButton(type: .system)
        x.translatesAutoresizingMaskIntoConstraints = false
        x.backgroundColor = UIColor(white: 0.95, alpha: 1)
        x.tintColor = .black
        x.layer.cornerRadius = 10
        x.setImage(UIImage(systemName: "xmark", withConfiguration:
            UIImage.SymbolConfiguration(pointSize: 9, weight: .bold)), for: .normal)
        x.layer.shadowColor = UIColor.black.cgColor
        x.layer.shadowOpacity = 0.35; x.layer.shadowRadius = 2
        x.layer.shadowOffset = CGSize(width: 0, height: 1)
        x.addAction(UIAction { [weak self] _ in
            LXOutbox.shared.removeAtt(index)
        }, for: .touchUpInside)
        wrap.addSubview(x)

        NSLayoutConstraint.activate([
            thumb.leadingAnchor.constraint(equalTo: wrap.leadingAnchor),
            thumb.topAnchor.constraint(equalTo: wrap.topAnchor, constant: 8),
            thumb.widthAnchor.constraint(equalToConstant: 58),
            thumb.heightAnchor.constraint(equalToConstant: 58),
            x.centerXAnchor.constraint(equalTo: thumb.trailingAnchor, constant: -3),
            x.centerYAnchor.constraint(equalTo: thumb.topAnchor, constant: 3),
            x.widthAnchor.constraint(equalToConstant: 20),
            x.heightAnchor.constraint(equalToConstant: 20)])
        return wrap
    }

    func buildMicMenu() -> UIMenu {
        let call = UIAction(title: "语音通话", image: UIImage(systemName: "phone")) { [weak self] _ in
            if LustreConfig.webless { LXCallSession.shared.startOutgoing() } else { self?.notifyListeners("cardAction", data: ["id": "call"]) }
        }
        let rec = UIAction(title: "发语音", image: UIImage(systemName: "mic")) { [weak self] _ in
            self?.recStart()
        }
        return UIMenu(children: [call, rec])
    }

    private var miniMenu: UIView?
    var modelSpecD: [String: Any] = {
        guard let d = UserDefaults.standard.data(forKey: NativeInputPlugin.modelSpecKey),
              let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any],
              (o["models"] as? [Any])?.isEmpty == false else { return [:] }
        return o
    }()

    @objc func modelSpec(_ call: CAPPluginCall) {
        var d: [String: Any] = [:]
        if let m = call.getArray("models") { d["models"] = m }
        if let e = call.getArray("efforts") { d["efforts"] = e }
        if let v = call.getString("ctxText") { d["ctxText"] = v }
        if let v = call.getFloat("ctxPct") { d["ctxPct"] = NSNumber(value: v) }
        if let v = call.getString("ctxFill") { d["ctxFill"] = v }
        if let v = call.getString("effortLabel") { d["effortLabel"] = v }
        if let v = call.getString("compactSub") { d["compactSub"] = v }
        if let v = call.getBool("plusOriginal") { d["plusOriginal"] = v }
        modelSpecD = d
        if JSONSerialization.isValidJSONObject(d),
           let data = try? JSONSerialization.data(withJSONObject: d) {
            UserDefaults.standard.set(data, forKey: NativeInputPlugin.modelSpecKey)
        }
        DispatchQueue.main.async { self.refreshSheetLive() }
        call.resolve(["ok": true])
    }

    static let modelSpecKey = "lx.model.spec"
    static let effortKey = "lx.effort"

    // 0929 她:列表里的 4.6 早就说好是 1M 那版。少了 [1m] 就是 20 万的窗口,上下文超了一切过去就被强制压缩
    // 1020 她:普通 4.6 和 4.6 1M 两个都放进来(现在的套餐里 1M 要另付额度,普通的才能直接用)
    static let modelNames: [(val: String, name: String)] = [
        ("claude-fable-5-1", "Fable 5.1"), ("claude-opus-5-5", "Opus 5.5"),
        ("claude-opus-5", "Opus 5"), ("claude-opus-4-6", "Opus 4.6"), ("claude-opus-4-6[1m]", "Opus 4.6 1M"),
        // 1001 她:Sonnet 5.5 先放进来,终端升级后直接能用(升级前终端不认识它,按 20 万窗口算)
        ("claude-opus-4-5", "Opus 4.5"), ("claude-sonnet-5-5", "Sonnet 5.5"),
        ("claude-sonnet-4-6", "Sonnet 4.6"),
    ]

    static func prettyModel(_ raw: String) -> String {
        if let n = modelNames.first(where: { $0.val == raw })?.name { return n }
        let base = raw.replacingOccurrences(of: "[1m]", with: "")
        if let n = modelNames.first(where: { $0.val.replacingOccurrences(of: "[1m]", with: "") == base })?.name { return n }
        guard base.hasPrefix("claude-") else { return raw }
        var parts = base.dropFirst(7).split(separator: "-").map(String.init)
        if let last = parts.last, last.count == 8, Int(last) != nil { parts.removeLast() }
        guard let fam = parts.first, parts.count > 1 else { return raw }
        return fam.prefix(1).uppercased() + fam.dropFirst() + " " + parts.dropFirst().joined(separator: ".")
    }
    static let effortNames: [(val: String, name: String)] = [
        ("low", "Low"), ("medium", "Medium"), ("high", "High"), ("xhigh", "X-High"), ("max", "Max"),
    ]

    static func nativeModelSpec(for line: String? = nil) -> [String: Any] {
        let sid = line ?? ChatListPlugin.live?.data.session ?? "__legacy__"
        let cur = LXSessionsAPI.modelBySid[sid].flatMap { $0.isEmpty ? nil : $0 }
            ?? LXUsage.model(for: sid)
        let eff = UserDefaults.standard.string(forKey: effortKey) ?? "max"
        // 1020:4.6 有普通和 1M 两个。cur 正好等于哪个就只勾哪个;
        // cur 来自 transcript 时从不带 [1m],那就两边去掉 [1m] 再比,只勾第一个对上的(普通版排在前面)
        let exactHit = modelNames.contains { $0.val == cur }
        let curBase = cur.replacingOccurrences(of: "[1m]", with: "")
        let firstBase: Int? = curBase.isEmpty ? nil
            : modelNames.firstIndex(where: { $0.val.replacingOccurrences(of: "[1m]", with: "") == curBase })
        let models: [[String: Any]] = modelNames.enumerated().map { i, m in
            ["val": m.val, "name": m.name,
             "active": exactHit ? (m.val == cur) : (i == firstBase)]
        }
        let efforts: [[String: Any]] = effortNames.map {
            ["val": $0.val, "name": $0.name, "active": $0.val == eff]
        }
        let curName = cur.isEmpty ? "" : prettyModel(cur)
        let effName = effortNames.first(where: { $0.val == eff })?.name ?? eff
        var out: [String: Any] = ["models": models, "efforts": efforts,
                                  "effortLabel": effName, "modelName": curName]
        if let c = LXUsage.ctx(for: sid) {
            out["ctxText"] = c.text
            out["ctxPct"] = NSNumber(value: c.pct)
            out["ctxFill"] = c.pct >= 85 ? "#CF5A5A" : (c.pct >= 65 ? "#CF8D5A" : "#A9D9EE")
        }
        return out
    }

    func ccCommand(_ kind: String, _ value: String, done: (([String: Any]) -> Void)? = nil) {
        guard let u = URL(string: LustreConfig.apiBase + "/app/cc_command") else { done?([:]); return }
        var body: [String: Any] = ["kind": kind, "value": value]
        let sid = ChatListPlugin.live?.data.session ?? ""
        if !sid.isEmpty, sid != "__legacy__" { body["session_id"] = sid }
        var r = URLRequest(url: u)
        r.httpMethod = "POST"
        r.setValue("Bearer " + LustreConfig.secret, forHTTPHeaderField: "Authorization")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try? JSONSerialization.data(withJSONObject: body)
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let j = d.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] } ?? [:]
            if let done { DispatchQueue.main.async { done(j) } }
        }.resume()
    }

    /// 1225 新路/旧路:relay 那边读写的开关,这里镜像一份,顶栏胶囊和模型卡用
    static let yanRouteKey = "lx.yan.route"
    static var yanMode: String { UserDefaults.standard.string(forKey: yanRouteKey) ?? "" }
    static func yanRouteName(_ m: String) -> String {
        m == "sdk" ? "Direct" : (m == "cli" ? "Claude Code" : "—")
    }
    static func fetchYanRoute(_ done: @escaping (String?) -> Void) {
        guard let u = URL(string: LustreConfig.apiBase + "/app/yan_mode") else { done(nil); return }
        var r = URLRequest(url: u)
        r.cachePolicy = .reloadIgnoringLocalCacheData
        r.setValue("Bearer " + LustreConfig.secret, forHTTPHeaderField: "Authorization")
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let m = d.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }?["mode"] as? String
            if let m, !m.isEmpty { UserDefaults.standard.set(m, forKey: yanRouteKey) }
            DispatchQueue.main.async { done(m) }
        }.resume()
    }
    static func setYanRoute(_ mode: String, _ done: @escaping (Bool) -> Void) {
        guard let u = URL(string: LustreConfig.apiBase + "/app/yan_mode") else { done(false); return }
        var r = URLRequest(url: u)
        r.httpMethod = "POST"
        r.setValue("Bearer " + LustreConfig.secret, forHTTPHeaderField: "Authorization")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try? JSONSerialization.data(withJSONObject: ["mode": mode, "session_id": "yan-main"])
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let j = d.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }
            let ok = (j?["ok"] as? Bool) ?? false
            let got = (j?["mode"] as? String) ?? mode
            if ok { UserDefaults.standard.set(got, forKey: yanRouteKey) }
            DispatchQueue.main.async { done(ok) }
        }.resume()
    }

    struct MiniRow {
        var icon: String? = nil
        var title: String
        var sub: String? = nil
        var checked = false
        var separatorAfter = false
        var action: () -> Void
    }

    func showMiniPanel(anchor: UIView?, rows: [MiniRow]) {
        guard miniMenu == nil, let host = card?.superview, let anchorV = anchor else { return }
        let overlay = UIControl(frame: host.bounds)
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overlay.addAction(UIAction { [weak self] _ in self?.hideMicMiniMenu() }, for: .touchUpInside)
        let panel = UIView()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.layer.cornerRadius = 14
        panel.clipsToBounds = true
        let blurFx: UIVisualEffect
        if #available(iOS 26.0, *) { blurFx = UIGlassEffect() }
        else { blurFx = UIBlurEffect(style: .systemThickMaterialDark) }
        let blur = UIVisualEffectView(effect: blurFx)
        blur.overrideUserInterfaceStyle = LXSheetInk.dark ? .dark : .light
        blur.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(blur)
        let col = UIStackView()
        col.axis = .vertical
        col.translatesAutoresizingMaskIntoConstraints = false
        for r in rows {
            let b = UIButton(type: .system)
            var cfg = UIButton.Configuration.plain()
            if let ic = r.icon {
                cfg.image = UIImage(systemName: ic, withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .regular))
                cfg.imagePadding = 10
            }
            cfg.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 14, bottom: 10, trailing: r.checked ? 8 : 16)
            var titleA = AttributedString(r.title, attributes: AttributeContainer([
                .font: UIFont.systemFont(ofSize: 15), .foregroundColor: LXSheetInk.text]))
            if let sub = r.sub, !sub.isEmpty {
                titleA += AttributedString("\n")
                titleA += AttributedString(sub, attributes: AttributeContainer([
                    .font: UIFont.systemFont(ofSize: 11.5), .foregroundColor: LXSheetInk.soft]))
            }
            cfg.attributedTitle = titleA
            cfg.titleLineBreakMode = .byWordWrapping
            b.configuration = cfg
            b.tintColor = LXSheetInk.text
            b.contentHorizontalAlignment = .leading
            if r.checked {
                let chk = UIImageView(image: UIImage(systemName: "checkmark",
                    withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .medium)))
                chk.tintColor = LXSheetInk.star
                chk.translatesAutoresizingMaskIntoConstraints = false
                b.addSubview(chk)
                NSLayoutConstraint.activate([
                    chk.trailingAnchor.constraint(equalTo: b.trailingAnchor, constant: -14),
                    chk.centerYAnchor.constraint(equalTo: b.centerYAnchor),
                ])
            }
            let act = r.action
            b.addAction(UIAction { [weak self] _ in self?.hideMicMiniMenu(); act() }, for: .touchUpInside)
            col.addArrangedSubview(b)
            if r.separatorAfter {
                let sep = UIView()
                sep.backgroundColor = LXSheetInk.sep
                sep.heightAnchor.constraint(equalToConstant: 1).isActive = true
                col.addArrangedSubview(sep)
            }
        }
        panel.addSubview(col)
        overlay.addSubview(panel)
        host.addSubview(overlay)
        let af = anchorV.convert(anchorV.bounds, to: host)
        var cons: [NSLayoutConstraint] = [
            blur.topAnchor.constraint(equalTo: panel.topAnchor), blur.bottomAnchor.constraint(equalTo: panel.bottomAnchor),
            blur.leadingAnchor.constraint(equalTo: panel.leadingAnchor), blur.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            col.topAnchor.constraint(equalTo: panel.topAnchor, constant: 4),
            col.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -4),
            col.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            col.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            panel.widthAnchor.constraint(lessThanOrEqualToConstant: 300),
            panel.bottomAnchor.constraint(equalTo: host.topAnchor, constant: af.minY - 8),
        ]
        if af.midX < host.bounds.width / 2 {
            cons.append(panel.leadingAnchor.constraint(equalTo: host.leadingAnchor, constant: max(10, af.minX)))
        } else {
            cons.append(panel.trailingAnchor.constraint(equalTo: host.leadingAnchor, constant: min(host.bounds.width - 10, af.maxX)))
        }
        NSLayoutConstraint.activate(cons)
        panel.transform = CGAffineTransform(translationX: 0, y: 6).scaledBy(x: 0.9, y: 0.9)
        UIView.animate(withDuration: 0.24, delay: 0, usingSpringWithDamping: 0.82, initialSpringVelocity: 0.3,
                       options: [.allowUserInteraction]) {
            panel.transform = .identity
        }
        miniMenu = overlay
    }

    private weak var sheetRef: LXCardSheet?
    private var compactPickRef: LXCompactPickList?
    private weak var originalCheckRef: UIImageView?
    // 模型卡 Context 行:数字 + 进度条宽度约束,外加它是哪条线的(用量按会话分开回来)
    private weak var ctxValueRef: UILabel?
    private weak var ctxWidthRef: NSLayoutConstraint?
    private var ctxSid = "__legacy__"

    private func sheetRow(title: String, sub: String? = nil, icon: String? = nil,
                          checked: Bool = false, chevron: Bool = false, value: String? = nil,
                          action: @escaping () -> Void) -> UIButton {
        let b = UIButton(type: .custom)
        b.contentHorizontalAlignment = .leading
        let h = UIStackView()
        h.translatesAutoresizingMaskIntoConstraints = false
        h.axis = .horizontal
        h.alignment = .center
        h.spacing = 12
        h.isUserInteractionEnabled = false
        if let ic = icon {
            let iv = UIImageView(image: UIImage(systemName: ic,
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .regular)))
            iv.tintColor = LXSheetInk.icon
            iv.setContentHuggingPriority(.required, for: .horizontal)
            h.addArrangedSubview(iv)
        }
        let col = UIStackView()
        col.axis = .vertical
        col.spacing = 2
        let t = UILabel()
        t.text = title
        t.font = LXBubbleCell.bodyFont().withSize(15)
        t.textColor = checked ? LXSheetInk.star : LXSheetInk.text
        col.addArrangedSubview(t)
        if let s = sub, !s.isEmpty {
            let sl = UILabel()
            sl.text = s
            sl.font = LXBubbleCell.bodyFont().withSize(12.5)
            sl.textColor = LXSheetInk.soft
            col.addArrangedSubview(sl)
        }
        h.addArrangedSubview(col)
        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        h.addArrangedSubview(spacer)
        if let v = value {
            let vl = UILabel()
            vl.text = v
            vl.font = LXCardSheet.anthro(15)
            vl.textColor = LXSheetInk.soft
            h.addArrangedSubview(vl)
        }
        if checked {
            let c = UIImageView(image: UIImage(systemName: "checkmark",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)))
            c.tintColor = LXSheetInk.star
            h.addArrangedSubview(c)
        }
        if chevron {
            let c = UIImageView(image: UIImage(systemName: "chevron.right",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .medium)))
            c.tintColor = LXSheetInk.faint
            h.addArrangedSubview(c)
        }
        b.addSubview(h)
        NSLayoutConstraint.activate([
            h.topAnchor.constraint(equalTo: b.topAnchor, constant: 10),
            h.bottomAnchor.constraint(equalTo: b.bottomAnchor, constant: -10),
            h.leadingAnchor.constraint(equalTo: b.leadingAnchor, constant: 16),
            h.trailingAnchor.constraint(equalTo: b.trailingAnchor, constant: -16),
        ])
        b.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return b
    }

    func dismissPlusSheet() { sheetRef?.dismissSheet() }

    func showPlusSheet() {
        guard sheetRef == nil, let host = card?.superview else { return }
        tv?.resignFirstResponder()
        let sheet = LXCardSheet(host: host, title: "Add to Chat")
        func tile(_ title: String, _ icon: String, _ id: String) -> UIButton {
            let b = UIButton(type: .custom)
            b.backgroundColor = LXSheetInk.tile
            b.layer.cornerRadius = 18
            let col = UIStackView()
            col.translatesAutoresizingMaskIntoConstraints = false
            col.axis = .vertical
            col.alignment = .center
            col.spacing = 8
            col.isUserInteractionEnabled = false
            let iv = UIImageView(image: id == "transfer" ? (LXPocketInk.swapIcon(size: 26) as UIImage?)
                : UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 22, weight: .light)))
            iv.tintColor = LXSheetInk.text
            let tl = UILabel()
            tl.text = title
            tl.font = LXBubbleCell.bodyFont().withSize(15)
            tl.textColor = LXSheetInk.text
            col.addArrangedSubview(iv)
            col.addArrangedSubview(tl)
            b.addSubview(col)
            NSLayoutConstraint.activate([
                col.centerXAnchor.constraint(equalTo: b.centerXAnchor),
                col.centerYAnchor.constraint(equalTo: b.centerYAnchor),
                b.heightAnchor.constraint(equalToConstant: 92),
            ])
            b.addAction(UIAction { [weak self] _ in
                self?.sheetRef?.dismissSheet()
                if id == "transfer" { LXPocketSheet.present() } else { self?.pickInto(id) }
            }, for: .touchUpInside)
            return b
        }
        var tileList = [tile("Camera", "camera", "addCamera"), tile("Photos", "photo.on.rectangle", "addPhotos")]
        // 1003 她的单:给他零花钱。只在他那条对话里有第三格
        if ChatListPlugin.live?.data.session == LXPocketSheet.session
            || (LustreConfig.isPreview && LustreConfig.previewFocus == "pocket") {
            tileList.append(tile("Transfer", "arrow.left.arrow.right", "transfer"))
        }
        let tiles = UIStackView(arrangedSubviews: tileList)
        tiles.axis = .horizontal
        tiles.distribution = .fillEqually
        tiles.spacing = 10
        sheet.content.addArrangedSubview(tiles)
        let box = LXCardSheet.cardBox()
        box.addArrangedSubview(sheetRow(title: "Add files", icon: "arrow.up.doc", chevron: true) { [weak self] in
            self?.sheetRef?.dismissSheet()
            self?.pickInto("addFiles")
        })
        box.addArrangedSubview(LXCardSheet.sep())
        let orig = (modelSpecD["plusOriginal"] as? Bool) ?? false
        let ob = UIButton(type: .custom)
        let oh = UIStackView()
        oh.translatesAutoresizingMaskIntoConstraints = false
        oh.axis = .horizontal
        oh.alignment = .center
        oh.spacing = 12
        oh.isUserInteractionEnabled = false
        let oc = UIImageView(image: UIImage(systemName: orig ? "checkmark.circle.fill" : "circle",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .regular)))
        oc.tintColor = LXSheetInk.icon
        originalCheckRef = oc
        let ol = UILabel()
        ol.text = "Original"
        ol.font = LXBubbleCell.bodyFont().withSize(15)
        ol.textColor = LXSheetInk.text
        oh.addArrangedSubview(oc)
        oh.addArrangedSubview(ol)
        ob.addSubview(oh)
        NSLayoutConstraint.activate([
            oh.topAnchor.constraint(equalTo: ob.topAnchor, constant: 10),
            oh.bottomAnchor.constraint(equalTo: ob.bottomAnchor, constant: -10),
            oh.leadingAnchor.constraint(equalTo: ob.leadingAnchor, constant: 16),
            oh.trailingAnchor.constraint(lessThanOrEqualTo: ob.trailingAnchor, constant: -16),
        ])
        ob.addAction(UIAction { [weak self] _ in
            guard let s = self else { return }
            let cur = (s.modelSpecD["plusOriginal"] as? Bool) ?? false
            s.modelSpecD["plusOriginal"] = !cur
            s.refreshSheetLive()
            LXOutbox.shared.original = !cur
        }, for: .touchUpInside)
        box.addArrangedSubview(ob)
        sheet.content.addArrangedSubview(box)
        host.addSubview(sheet)
        sheetRef = sheet
    }

    func showModelSheet() {
        LXUsage.refresh()
        if modelSpecD["models"] == nil || LustreConfig.webless {
            var d = NativeInputPlugin.nativeModelSpec()
            for (k, v) in modelSpecD where d[k] == nil { d[k] = v }
            modelSpecD = d
        }
        guard sheetRef == nil, let host = card?.superview else {
            return
        }
        tv?.resignFirstResponder()
        guard (modelSpecD["models"] as? [Any])?.isEmpty == false else {
            notifyListeners("cardAction", data: ["id": "model"])
            return
        }
        let sheet = LXCardSheet(host: host, title: "Select model")
        buildModelMain(into: sheet)
        host.addSubview(sheet)
        sheetRef = sheet
        let was = NativeInputPlugin.yanMode
        NativeInputPlugin.fetchYanRoute { [weak self, weak sheet] m in
            guard let s = self, let sh = sheet, let m, m != was, s.sheetPage == "main" else { return }
            s.buildModelMain(into: sh)
        }
    }

    private var sheetPage = "main"

    func dismissSheet() { sheetRef?.dismissSheet() }

    func previewModelSheet(host: UIView, route: Bool) {
        var d = NativeInputPlugin.nativeModelSpec()
        for (k, v) in modelSpecD where d[k] == nil { d[k] = v }
        modelSpecD = d
        let sh = LXCardSheet(host: host, title: "Select model")
        buildModelMain(into: sh)
        if route { buildRoutePage(into: sh) }
        sheetRef = sh
    }

    /// Context 行的数字、进度条比例和颜色:建卡和用量刷新共用这一份,两边不会算岔
    private static func ctxRow(_ d: [String: Any]) -> (text: String, mult: CGFloat, fill: UIColor)? {
        guard let t = d["ctxText"] as? String, !t.isEmpty else { return nil }
        let pct = CGFloat(min(100, max(0, (d["ctxPct"] as? NSNumber)?.doubleValue ?? 0))) / 100
        let fill = (d["ctxFill"] as? String).flatMap(NativeInputPlugin.color)
            ?? UIColor(red: 0.85, green: 0.60, blue: 0.34, alpha: 1)
        return (t, max(0.01, pct), fill)
    }

    private func buildModelMain(into sheet: LXCardSheet) {
        sheetPage = "main"
        sheet.content.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if let ctx = NativeInputPlugin.ctxRow(modelSpecD) {
            let box = LXCardSheet.cardBox()
            let wrap = UIView()
            let lab = UILabel()
            lab.translatesAutoresizingMaskIntoConstraints = false
            lab.text = "Context"
            lab.font = LXCardSheet.anthro(15)
            lab.textColor = LXSheetInk.soft
            let val = UILabel()
            val.translatesAutoresizingMaskIntoConstraints = false
            val.text = ctx.text
            val.font = LXCardSheet.anthro(14)
            val.textColor = LXSheetInk.text
            let track = UIView()
            track.translatesAutoresizingMaskIntoConstraints = false
            track.backgroundColor = LXSheetInk.track
            track.layer.cornerRadius = 3
            let fill = UIView()
            fill.translatesAutoresizingMaskIntoConstraints = false
            fill.backgroundColor = ctx.fill
            fill.layer.cornerRadius = 3
            track.addSubview(fill)
            wrap.addSubview(lab); wrap.addSubview(val); wrap.addSubview(track)
            let fillW = fill.widthAnchor.constraint(equalTo: track.widthAnchor, multiplier: ctx.mult)
            NSLayoutConstraint.activate([
                lab.topAnchor.constraint(equalTo: wrap.topAnchor, constant: 12),
                lab.leadingAnchor.constraint(equalTo: wrap.leadingAnchor, constant: 16),
                val.centerYAnchor.constraint(equalTo: lab.centerYAnchor),
                val.trailingAnchor.constraint(equalTo: wrap.trailingAnchor, constant: -16),
                track.topAnchor.constraint(equalTo: lab.bottomAnchor, constant: 9),
                track.leadingAnchor.constraint(equalTo: wrap.leadingAnchor, constant: 16),
                track.trailingAnchor.constraint(equalTo: wrap.trailingAnchor, constant: -16),
                track.heightAnchor.constraint(equalToConstant: 6),
                track.bottomAnchor.constraint(equalTo: wrap.bottomAnchor, constant: -13),
                fill.topAnchor.constraint(equalTo: track.topAnchor),
                fill.bottomAnchor.constraint(equalTo: track.bottomAnchor),
                fill.leadingAnchor.constraint(equalTo: track.leadingAnchor),
                fillW,
            ])
            ctxValueRef = val
            ctxWidthRef = fillW
            ctxSid = ChatListPlugin.live?.data.session ?? "__legacy__"
            box.addArrangedSubview(wrap)
            sheet.content.addArrangedSubview(box)
        }
        let mbox = LXCardSheet.cardBox()
        let models = (modelSpecD["models"] as? [Any]) ?? []
        for (i, m) in models.enumerated() {
            guard let d = m as? [String: Any], let vid = d["val"] as? String else { continue }
            mbox.addArrangedSubview(sheetRow(title: (d["name"] as? String) ?? vid,
                                             sub: nil,
                                             checked: (d["active"] as? Bool) ?? false) { [weak self] in
                guard let s = self else { return }
                if let arr = s.modelSpecD["models"] as? [[String: Any]] {
                    s.modelSpecD["models"] = arr.map { row -> [String: Any] in
                        var r = row; r["active"] = (r["val"] as? String) == vid; return r
                    }
                }
                s.sheetRef?.dismissSheet()
                s.ccCommand("model", vid)
                LXSessionsAPI.rememberModel(ChatListPlugin.live?.data.session ?? "__legacy__", vid)
            })
            if i < models.count - 1 { mbox.addArrangedSubview(LXCardSheet.sep()) }
        }
        sheet.content.addArrangedSubview(mbox)
        let ebox = LXCardSheet.cardBox()
        ebox.addArrangedSubview(sheetRow(title: "Effort", chevron: true,
                                         value: (modelSpecD["effortLabel"] as? String) ?? "") { [weak self, weak sheet] in
            guard let s = self, let sh = sheet else { return }
            s.buildEffortPage(into: sh)
        })
        sheet.content.addArrangedSubview(ebox)
        if ChatListPlugin.live?.data.session == "yan-main" || LustreConfig.previewFocus == "sdk" {
            let rbox = LXCardSheet.cardBox()
            rbox.addArrangedSubview(sheetRow(title: "Route", chevron: true,
                                             value: NativeInputPlugin.yanRouteName(NativeInputPlugin.yanMode)) { [weak self, weak sheet] in
                guard let s = self, let sh = sheet else { return }
                s.buildRoutePage(into: sh)
            })
            sheet.content.addArrangedSubview(rbox)
        }
        let cbox = LXCardSheet.cardBox()
        cbox.addArrangedSubview(sheetRow(title: "Compact") { [weak self] in
            guard let s = self else { return }
            s.sheetRef?.dismissSheet()
            s.ccCommand("compact", "") { j in
                guard (j["select"] as? Bool) == true else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { s.showCompactSelect() }
            }
        })
        sheet.content.addArrangedSubview(cbox)
    }

    private func buildRoutePage(into sheet: LXCardSheet) {
        sheetPage = "route"
        sheet.content.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let back = LXCardSheet.cardBox()
        back.addArrangedSubview(sheetRow(title: "‹ Route", value: "") { [weak self, weak sheet] in
            guard let s = self, let sh = sheet else { return }
            s.buildModelMain(into: sh)
        })
        sheet.content.addArrangedSubview(back)
        let box = LXCardSheet.cardBox()
        let rows: [(val: String, title: String, sub: String)] = [
            ("sdk", "Direct", "New route · SDK"),
            ("cli", "Claude Code", "Old route · terminal"),
        ]
        let cur = NativeInputPlugin.yanMode
        for (i, r) in rows.enumerated() {
            box.addArrangedSubview(sheetRow(title: r.title, sub: r.sub, checked: cur == r.val) { [weak self] in
                guard let s = self else { return }
                NativeInputPlugin.setYanRoute(r.val) { ok in
                    if !ok {
                        LXToast.show("Couldn't switch route", host: s.card?.superview)
                        return
                    }
                    s.sheetRef?.dismissSheet()
                    LXToast.show("Route: " + (r.val == "sdk" ? "Direct" : "Claude Code"), host: s.card?.superview)
                }
            })
            if i < rows.count - 1 { box.addArrangedSubview(LXCardSheet.sep()) }
        }
        sheet.content.addArrangedSubview(box)
    }

    private func buildEffortPage(into sheet: LXCardSheet) {
        sheetPage = "effort"
        sheet.content.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let back = LXCardSheet.cardBox()
        back.addArrangedSubview(sheetRow(title: "‹ Effort", value: "") { [weak self, weak sheet] in
            guard let s = self, let sh = sheet else { return }
            s.buildModelMain(into: sh)
        })
        sheet.content.addArrangedSubview(back)
        let ebox = LXCardSheet.cardBox()
        let efforts = (modelSpecD["efforts"] as? [Any]) ?? []
        for (i, e) in efforts.enumerated() {
            guard let d = e as? [String: Any], let vid = d["val"] as? String else { continue }
            let label = (d["label"] as? String) ?? vid
            ebox.addArrangedSubview(sheetRow(title: label,
                                             checked: (d["active"] as? Bool) ?? false) { [weak self] in
                guard let s = self else { return }
                if let arr = s.modelSpecD["efforts"] as? [[String: Any]] {
                    s.modelSpecD["efforts"] = arr.map { row -> [String: Any] in
                        var r = row; r["active"] = (r["val"] as? String) == vid; return r
                    }
                }
                s.modelSpecD["effortLabel"] = label
                s.sheetRef?.dismissSheet()
                s.ccCommand("effort", vid)
                UserDefaults.standard.set(vid, forKey: NativeInputPlugin.effortKey)
            })
            if i < efforts.count - 1 { ebox.addArrangedSubview(LXCardSheet.sep()) }
        }
        sheet.content.addArrangedSubview(ebox)
    }

    static func fetchCompactCandidates(_ done: @escaping ([[String: Any]]) -> Void) {
        if LustreConfig.isPreview {
            let ts = ISO8601DateFormatter().string(from: Date())
            done([
                ["id": 1, "ts": ts, "from": "human", "kind": "user", "text": "Sample line one she said, kept word for word if ticked."],
                ["id": 2, "ts": ts, "from": "ai", "kind": "reply", "text": "Sample reply line, a little longer so it wraps onto a second line and is cut off at the end of it with an ellipsis."],
                ["id": 3, "ts": ts, "from": "human", "kind": "user", "text": "Another sample line."],
            ])
            return
        }
        guard let u = URL(string: LustreConfig.apiBase + "/app/sdk_compact_candidates?session_id=yan-main") else { done([]); return }
        var r = URLRequest(url: u)
        r.cachePolicy = .reloadIgnoringLocalCacheData
        r.setValue("Bearer " + LustreConfig.secret, forHTTPHeaderField: "Authorization")
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let arr = d.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }?["candidates"] as? [[String: Any]] ?? []
            DispatchQueue.main.async { done(arr) }
        }.resume()
    }

    static func postSdkCompact(_ keep: [Int], _ done: @escaping (Bool) -> Void) {
        if LustreConfig.isPreview { done(true); return }
        guard let u = URL(string: LustreConfig.apiBase + "/app/sdk_compact") else { done(false); return }
        var r = URLRequest(url: u)
        r.httpMethod = "POST"
        r.setValue("Bearer " + LustreConfig.secret, forHTTPHeaderField: "Authorization")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try? JSONSerialization.data(withJSONObject: ["session_id": "yan-main", "keep_ids": keep])
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let ok = (d.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }?["ok"] as? Bool) ?? false
            DispatchQueue.main.async { done(ok) }
        }.resume()
    }

    func showCompactSelect(host hostOverride: UIView? = nil) {
        guard sheetRef == nil, let host = hostOverride ?? card?.superview ?? ChatListPlugin.live?.bridge?.viewController?.view else { return }
        tv?.resignFirstResponder()
        let sheet = LXCardSheet(host: host, title: "Compact", onDismiss: { [weak self] in self?.compactPickRef = nil })
        let desc = UILabel()
        desc.numberOfLines = 0
        desc.font = LXBubbleCell.bodyFont().withSize(12.5)
        desc.textColor = LXSheetInk.soft
        desc.text = "Tick the lines to keep word for word. Leave none ticked and he picks ~52 rounds himself."
        sheet.content.addArrangedSubview(desc)

        let box = LXCardSheet.cardBox()
        sheet.content.addArrangedSubview(box)

        let goBox = LXCardSheet.cardBox()
        let go = UIButton(type: .custom)
        go.setTitle("Compact (he picks ~52)", for: .normal)
        go.setTitleColor(LXSheetInk.star, for: .normal)
        go.titleLabel?.font = LXBubbleCell.bodyFont().withSize(15)
        go.heightAnchor.constraint(equalToConstant: 46).isActive = true
        go.isEnabled = false
        go.alpha = 0.45
        goBox.addArrangedSubview(go)
        sheet.content.addArrangedSubview(goBox)

        var picked = Set<Int>()
        var candIds: [Int] = []
        func paintGo() {
            go.setTitle(picked.isEmpty ? "Compact (he picks ~52)" : "Compact (keep \(picked.count))", for: .normal)
        }
        go.addAction(UIAction { [weak self, weak host] _ in
            guard let s = self else { return }
            go.isEnabled = false
            let keep = candIds.filter { picked.contains($0) }
            NativeInputPlugin.postSdkCompact(keep) { ok in
                if ok {
                    s.sheetRef?.dismissSheet()
                    LXToast.show("Compact started", host: host)
                } else {
                    go.isEnabled = true
                    LXToast.show("Couldn't start compact", host: host)
                }
            }
        }, for: .touchUpInside)

        let loading = UILabel()
        loading.text = "Loading…"
        loading.font = LXBubbleCell.bodyFont().withSize(13)
        loading.textColor = LXSheetInk.soft
        loading.textAlignment = .center
        loading.heightAnchor.constraint(equalToConstant: 60).isActive = true
        box.addArrangedSubview(loading)

        self.sheetRef = sheet

        NativeInputPlugin.fetchCompactCandidates { [weak self, weak sheet, weak box] rows in
            guard let s = self, let sh = sheet, s.sheetRef === sh, let bx = box else { return }
            loading.removeFromSuperview()
            if rows.isEmpty {
                let e = UILabel()
                e.text = "Nothing to pick"
                e.font = LXBubbleCell.bodyFont().withSize(13)
                e.textColor = LXSheetInk.soft
                e.textAlignment = .center
                e.heightAnchor.constraint(equalToConstant: 60).isActive = true
                bx.addArrangedSubview(e)
                return
            }
            // 1229: list scrolls in a reused table view instead of building every row view up front (2500+ rows froze the app).
            var items: [LXCompactPickList.Item] = []
            for r in rows {
                guard let id = r["id"] as? NSNumber, let txt = r["text"] as? String else { continue }
                let mid = id.intValue
                candIds.append(mid)
                let who = ((r["from"] as? String) ?? "ai") == "human" ? "Her" : LXNick.yan
                let ts = (r["ts"] as? String).flatMap { LXChatData.parseTs($0) }.map { LXChatData.timeFmt.string(from: $0) } ?? ""
                let flat = txt.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
                let clip = String(flat.prefix(120))
                items.append(.init(id: mid, head: ts.isEmpty ? who : who + " · " + ts,
                                   body: clip.count < flat.count ? clip + "…" : clip))
            }
            let listView = LXCompactPickList(items: items)
            listView.onChange = { [weak listView] in
                picked = listView?.picked ?? []
                paintGo()
            }
            s.compactPickRef = listView
            let tv = UITableView()
            tv.translatesAutoresizingMaskIntoConstraints = false
            tv.backgroundColor = .clear
            tv.separatorStyle = .none
            tv.rowHeight = listView.rowH
            tv.estimatedRowHeight = listView.rowH
            tv.showsVerticalScrollIndicator = true
            tv.alwaysBounceVertical = true
            tv.dataSource = listView
            tv.delegate = listView
            tv.register(LXCompactPickCell.self, forCellReuseIdentifier: "LXCompactPickCell")
            tv.heightAnchor.constraint(equalToConstant: min(320, CGFloat(items.count) * listView.rowH)).isActive = true
            bx.addArrangedSubview(tv)
            go.isEnabled = true
            go.alpha = 1
            paintGo()
        }
    }

    func refreshSheetLive() {
        if let oc = originalCheckRef {
            let orig = (modelSpecD["plusOriginal"] as? Bool) ?? false
            oc.image = UIImage(systemName: orig ? "checkmark.circle.fill" : "circle",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .regular))

        }
    }

    /// 0925:用量刷新回来,开着的模型卡只原地换 Context 的数字、进度条宽度和颜色——不重建、不动画
    private func refreshCtxLive() {
        guard sheetRef != nil, let v = ctxValueRef, let w = ctxWidthRef,
              let fill = w.firstItem as? UIView, let track = w.secondItem as? UIView,
              let c = NativeInputPlugin.ctxRow(NativeInputPlugin.nativeModelSpec(for: ctxSid)) else { return }
        if v.text != c.text { v.text = c.text }
        fill.backgroundColor = c.fill
        if w.multiplier != c.mult {
            w.isActive = false
            let nw = fill.widthAnchor.constraint(equalTo: track.widthAnchor, multiplier: c.mult)
            nw.isActive = true
            ctxWidthRef = nw
        }
        UIView.performWithoutAnimation { v.superview?.layoutIfNeeded() }
    }

    func showMicMiniMenu() {
        // 头像样式挂在左边的语音圆上(左对齐往右长),普通样式照旧挂右边麦克风(右对齐)
        guard miniMenu == nil, let host = card?.superview, let anchor = (avatarOn ? avVoiceBtn : micBtn) else { return }
        let overlay = UIControl(frame: host.bounds)
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overlay.addAction(UIAction { [weak self] _ in self?.hideMicMiniMenu() }, for: .touchUpInside)
        let panel = UIView()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.layer.cornerRadius = 14
        panel.clipsToBounds = true
        let blurFx: UIVisualEffect
        if #available(iOS 26.0, *) { blurFx = UIGlassEffect() }
        else { blurFx = UIBlurEffect(style: .systemThickMaterialDark) }
        let blur = UIVisualEffectView(effect: blurFx)
        blur.overrideUserInterfaceStyle = LXSheetInk.dark ? .dark : .light
        blur.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(blur)
        let col = UIStackView()
        col.axis = .vertical
        col.translatesAutoresizingMaskIntoConstraints = false
        func row(_ title: String, _ icon: String, _ act: @escaping () -> Void) -> UIButton {
            let b = UIButton(type: .system)
            var cfg = UIButton.Configuration.plain()
            cfg.image = UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .regular))
            cfg.imagePadding = 10
            cfg.contentInsets = NSDirectionalEdgeInsets(top: 11, leading: 14, bottom: 11, trailing: 16)
            cfg.attributedTitle = AttributedString(title, attributes: AttributeContainer([
                .font: UIFont.systemFont(ofSize: 15), .foregroundColor: LXSheetInk.text]))
            b.configuration = cfg
            b.tintColor = LXSheetInk.text
            b.contentHorizontalAlignment = .leading
            b.addAction(UIAction { [weak self] _ in self?.hideMicMiniMenu(); act() }, for: .touchUpInside)
            return b
        }
        col.addArrangedSubview(row("发语音", "mic") { [weak self] in self?.recStart() })
        col.addArrangedSubview(row("语音通话", "phone") { [weak self] in
            if LustreConfig.webless { LXCallSession.shared.startOutgoing() } else { self?.notifyListeners("cardAction", data: ["id": "call"]) }
        })
        panel.addSubview(col)
        overlay.addSubview(panel)
        host.addSubview(overlay)
        let af = anchor.convert(anchor.bounds, to: host)
        NSLayoutConstraint.activate([
            blur.topAnchor.constraint(equalTo: panel.topAnchor), blur.bottomAnchor.constraint(equalTo: panel.bottomAnchor),
            blur.leadingAnchor.constraint(equalTo: panel.leadingAnchor), blur.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            col.topAnchor.constraint(equalTo: panel.topAnchor, constant: 4),
            col.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -4),
            col.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            col.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            // 两种样式的语音键都在最右,菜单右边对齐按键右边往左长
            panel.trailingAnchor.constraint(equalTo: host.leadingAnchor, constant: af.maxX),
            panel.bottomAnchor.constraint(equalTo: host.topAnchor, constant: af.minY - 8),
        ])
        panel.transform = CGAffineTransform(translationX: 0, y: 6).scaledBy(x: 0.9, y: 0.9)
        UIView.animate(withDuration: 0.24, delay: 0, usingSpringWithDamping: 0.82, initialSpringVelocity: 0.3,
                       options: [.allowUserInteraction]) {
            panel.transform = .identity
        }
        miniMenu = overlay
    }
    func hideMicMiniMenu() {
        let m = miniMenu; miniMenu = nil
        UIView.animate(withDuration: 0.15, animations: { m?.alpha = 0 }) { _ in m?.removeFromSuperview() }
    }

    func recStart() {
        guard recorder == nil else { return }
        let sess = AVAudioSession.sharedInstance()
        sess.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                guard let self else { return }
                guard granted else { self.notifyListeners("recDenied", data: [:]); self.micDeniedToast(); return }
                LXRadioAudio.yieldToMic()
                do {
                    try sess.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
                    try sess.setActive(true)
                    let url = FileManager.default.temporaryDirectory.appendingPathComponent("lx-rec.m4a")
                    try? FileManager.default.removeItem(at: url)
                    let settings: [String: Any] = [
                        AVFormatIDKey: kAudioFormatMPEG4AAC,
                        AVSampleRateKey: 44100,
                        AVNumberOfChannelsKey: 1,
                        AVEncoderBitRateKey: 64000
                    ]
                    let r = try AVAudioRecorder(url: url, settings: settings)
                    r.record()
                    self.recorder = r
                    self.recURL = url
                    self.recT0 = Date()
                    self.enterRecUI()
                } catch {
                    self.notifyListeners("recDenied", data: ["err": "\(error)"])
                    self.micDeniedToast()
                }
            }
        }
    }

    func recStop(send: Bool) {
        guard let r = recorder else { return }
        let dur = r.currentTime
        r.stop()
        recorder = nil
        exitRecUI()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        let url = recURL
        recURL = nil
        guard send, let u = url else {
            if let u = url { try? FileManager.default.removeItem(at: u) }
            return
        }
        if let d = try? Data(contentsOf: u) {
            LXOutbox.shared.sendVoice(d, mime: "audio/mp4", duration: Int(dur.rounded()))
        }
        try? FileManager.default.removeItem(at: u)
    }

    func enterRecUI() {
        guard let mic = micBtn else { return }
        hideMicMiniMenu()
        if avatarOn {
            recVisual(true)
        } else {
            mic.tintColor = .systemRed
            mic.setTitle(" 0:00", for: .normal)
            micWC?.constant = 78
            recCancelBtn?.isHidden = false
        }
        card?.superview?.layoutIfNeeded()
        recTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self, let t0 = self.recT0 else { return }
            let s = Int(Date().timeIntervalSince(t0))
            if self.avatarOn { self.avRecL?.text = String(format: "%d:%02d", s / 60, s % 60); return }
            self.micBtn?.setTitle(String(format: " %d:%02d", s / 60, s % 60), for: .normal)
        }
    }

    func exitRecUI() {
        recTimer?.invalidate(); recTimer = nil
        recT0 = nil
        guard let mic = micBtn else { return }
        if avatarOn {
            recVisual(false)
        } else {
            mic.setTitle(nil, for: .normal)
            mic.tintColor = chipFgC
            micWC?.constant = 34
            recCancelBtn?.isHidden = true
        }
        card?.superview?.layoutIfNeeded()
    }

    /// 录音时的样子。普通样式:麦克风变红变宽 + 左边出 ×(照旧,只在录音中切样式时走这里);
    /// 头像样式:语音圆和药丸左边的点用星芒色(0926 她:不要红),点 + 计时,× 占发送键的位;字先收起来,键盘也收(免得往看不见的框里打字)
    func recVisual(_ on: Bool, animated: Bool = true) {
        guard avatarOn else {
            micBtn?.tintColor = on ? UIColor.systemRed : chipFgC
            micBtn?.setTitle(on ? " 0:00" : nil, for: .normal)
            micWC?.constant = on ? 78 : 34
            recCancelBtn?.isHidden = !on
            return
        }
        avVoiceBtn?.tintColor = on ? NativeInputPlugin.starTint : avFgC
        avRecDot?.backgroundColor = NativeInputPlugin.starTint
        avRecDot?.isHidden = !on
        avRecL?.isHidden = !on
        if on {
            let s = Int(Date().timeIntervalSince(recT0 ?? Date()))
            avRecL?.text = String(format: "%d:%02d", s / 60, s % 60)
            tv?.resignFirstResponder()
        }
        tv?.isHidden = on
        recCancelBtn?.isHidden = !on
        syncAvatarSend(animated: animated && !on)
    }

    func updateCardHeight() {
        guard let t = tv, let hC = cardHeightC else { return }
        if avatarOn, let pillHC = avPillHC {
            // 头像样式:药丸 = 上面的附件条 + 字 + 下面的引用条,一行字时字在 40 里上下正中(上下各留 pad);
            // 有引用条时字底不再留 pad,改成 4 + 条高 + 6。
            // 卡片 = max(43, 药丸 + 3)(三样都 40 高、底抬 3,卡顶就是三样的顶),最高还是 cardMaxH,再多就在框里滚
            let chain = 6 + (attsHC?.constant ?? 0)
            let tray: CGFloat = attsCount > 0 ? chain + 5 : 0
            let content = t.contentSize.height
            let pad = max(0, (40 - content) / 2)
            let below = quoteIsOn ? (quoteTopC?.constant ?? 0) + (quoteHC?.constant ?? 0) + 6 : pad
            let pill = min(cardMaxH - 3, max(40, tray + pad + content + below))
            let sets: [(NSLayoutConstraint?, CGFloat)] = [
                (tvTopC, tray + pad - chain), (avQuoteBotC, quoteIsOn ? 6 : pad), (pillHC, pill), (hC, max(43, pill + 3))]
            var moved = false
            for (c, v) in sets {
                if let c, abs(c.constant - v) > 0.5 { c.constant = v; moved = true }
            }
            if moved { card?.superview?.layoutIfNeeded() }
            t.scrollRangeToVisible(t.selectedRange)
            return
        }
        let trayH = (attsHC?.constant ?? 0) + (quoteTopC?.constant ?? 0)
                  + (quoteHC?.constant ?? 0) + (tvTopC?.constant ?? 0)
        let chrome: CGFloat = 6 + 2 + 8 + 34 + trayH
        let want = min(cardMaxH, max(cardMinH, t.contentSize.height + chrome))
        if abs(hC.constant - want) > 0.5 {
            hC.constant = want
            card?.superview?.layoutIfNeeded()
        }
        t.scrollRangeToVisible(t.selectedRange)
    }

    public func textViewDidChange(_ textView: UITextView) { pushChange(); updateCardHeight() }
    func pushChange() {
        guard let t = tv else { return }
        if card != nil, !cardV_suspended() { phLabel?.isHidden = !(t.text ?? "").isEmpty }
        syncSendIcon()
        notifyListeners("textChanged", data: [
            "text": t.text ?? "",
            "height": Double(t.contentSize.height)
        ])
    }

    func syncSendIcon() {
        let has = !((tv?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            || !LXOutbox.shared.staged.isEmpty
        if has != sendHasText {
            sendHasText = has
            updateSendIcon()
        }
    }
    public func textViewDidBeginEditing(_ textView: UITextView) {
        notifyListeners("focusChanged", data: ["focused": true])
    }
    public func textViewDidEndEditing(_ textView: UITextView) {
        notifyListeners("focusChanged", data: ["focused": false])
    }

    func hookKeyboard() {
        let nc = NotificationCenter.default
        let handler: (Notification) -> Void = { [weak self] note in
            guard let self, self.tv != nil else { return }
            guard let end = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
            let screenH = UIScreen.main.bounds.height
            let h = max(0, screenH - end.origin.y)
            let inset = self.bridge?.webView?.safeAreaInsets.bottom ?? 0
            self.notifyListeners("keyboard", data: ["height": Double(h), "inset": Double(inset)])
        }
        kbTokens.append(nc.addObserver(forName: UIResponder.keyboardWillChangeFrameNotification, object: nil, queue: .main, using: handler))
        kbTokens.append(nc.addObserver(forName: UIResponder.keyboardWillHideNotification, object: nil, queue: .main, using: handler))
    }

    static func color(_ hex: String) -> UIColor? {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt64(s, radix: 16) else { return nil }
        return UIColor(red: CGFloat((v >> 16) & 0xFF) / 255,
                       green: CGFloat((v >> 8) & 0xFF) / 255,
                       blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }
}

class LXTextView: UITextView {
    weak var owner: NativeInputPlugin?
    override func didMoveToSuperview() {
        super.didMoveToSuperview()
        contentInsetAdjustmentBehavior = .never
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        if markedTextRange != nil { ImeLine.lowerAll(self) }
        guard (text ?? "").isEmpty else { return }
        if contentOffset != .zero { contentOffset = .zero }
        owner?.layoutPlaceholder()
    }
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        if action == #selector(paste(_:)), UIPasteboard.general.hasImages { return true }
        return super.canPerformAction(action, withSender: sender)
    }
    override func paste(_ sender: Any?) {
        let pb = UIPasteboard.general
        if pb.hasImages, let img = pb.image, let data = img.jpegData(compressionQuality: 0.9) {
            let f: [String: Any] = ["data": data.base64EncodedString(), "mime": "image/jpeg",
                                    "name": "pasted.jpg", "kind": "image",
                                    "width": Int(img.size.width), "height": Int(img.size.height)]
            if LustreConfig.webless {
                LXOutbox.shared.addPicked([f])
            } else {
                owner?.notifyListeners("pasteImage", data: f)
            }
            return
        }
        super.paste(sender)
    }
}

enum ApnsToken {
    private static let key = "lustre.apns.registered"
    static var latest: String? {
        didSet {
            guard let t = latest, !t.isEmpty else { return }
            UserDefaults.standard.set(t, forKey: key)
            if LustreConfig.webless { upload(t) }
        }
    }
    private static let sentKey = "lustre.apns.sent"
    static func upload(_ t: String) {
        guard UserDefaults.standard.string(forKey: sentKey) != t,
              let u = URL(string: LustreConfig.apiBase + "/app/apns_token") else { return }
        var r = URLRequest(url: u)
        r.httpMethod = "POST"
        r.setValue("Bearer " + LustreConfig.secret, forHTTPHeaderField: "Authorization")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try? JSONSerialization.data(withJSONObject: ["token": t])
        URLSession.shared.dataTask(with: r) { _, resp, _ in
            if (resp as? HTTPURLResponse)?.statusCode == 200 { UserDefaults.standard.set(t, forKey: sentKey) }
        }.resume()
    }
    static var serverPushOwns: Bool {
        if let t = latest, !t.isEmpty { return true }
        return !(UserDefaults.standard.string(forKey: key) ?? "").isEmpty
    }
}

// 0925 她的单:给两位随时改备注。所有显示名字的地方都读这里;没设过就用原来的名字。
// 存在服务器 /app/nicknames(来电、通知也用它),本机留一份缓存开机就有。
enum LXNick {
    private static let key = "lx.nicknames"
    private static var cache: [String: String] =
        (UserDefaults.standard.dictionary(forKey: key) as? [String: String]) ?? [:]
    static let changed = Notification.Name("lx.nick.changed")

    static var zhaoSet: String? { let v = cache["zhao"] ?? ""; return v.isEmpty ? nil : v }
    static var yanSet: String? { let v = cache["yan"] ?? ""; return v.isEmpty ? nil : v }
    static var zhao: String { zhaoSet ?? String(repeating: "__LX_ZHAO__", count: 2) }
    /// 1005 她自己的名字(朋友圈里用):服务器上存着,App 不写死;没拉到过就空着
    static var human: String { cache["human"] ?? "" }
    static var yan: String { yanSet ?? "__LX_YAN__" }
    /// 按会话认人:他那条线 / 昭这条(空或 __legacy__) / 其余新会话
    static func of(session sid: String) -> String {
        if sid == "yan-main" { return yan }
        if sid.isEmpty || sid == "__legacy__" { return zhao }
        return "Lustre"
    }

    private static func store(_ d: [String: String]) {
        guard d != cache else { return }
        cache = d
        UserDefaults.standard.set(d, forKey: key)
        DispatchQueue.main.async { NotificationCenter.default.post(name: changed, object: nil) }
    }
    private static func req(_ method: String, _ body: [String: Any]? = nil) -> URLRequest? {
        guard !LustreConfig.secret.isEmpty, let u = URL(string: LustreConfig.apiBase + "/app/nicknames") else { return nil }
        var r = URLRequest(url: u, timeoutInterval: 12)
        r.httpMethod = method
        r.setValue("Bearer " + LustreConfig.secret, forHTTPHeaderField: "Authorization")
        if let b = body {
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.httpBody = try? JSONSerialization.data(withJSONObject: b)
        }
        return r
    }
    private static func parse(_ data: Data?) -> [String: String]? {
        guard let data, let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return nil }
        var d = ["zhao": (o["zhao"] as? String) ?? "", "yan": (o["yan"] as? String) ?? ""]
        if let h = o["human"] as? String { d["human"] = h }
        return d
    }
    static func refresh() {
        guard let r = req("GET") else { return }
        URLSession.shared.dataTask(with: r) { data, resp, _ in
            guard (resp as? HTTPURLResponse)?.statusCode == 200, let d = parse(data) else { return }
            store(d)
        }.resume()
    }
    /// who: "zhao" / "yan";空字符串 = 恢复默认名字
    static func set(_ who: String, _ name: String, done: @escaping (Bool) -> Void) {
        guard let r = req("POST", [who: name.trimmingCharacters(in: .whitespacesAndNewlines)]) else { done(false); return }
        URLSession.shared.dataTask(with: r) { data, resp, _ in
            let ok = (resp as? HTTPURLResponse)?.statusCode == 200
            if ok, let d = parse(data) { store(d) }
            DispatchQueue.main.async { done(ok) }
        }.resume()
    }
}
