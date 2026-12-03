import SafariServices
import UIKit
import WebKit

final class ReaderController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private static let home = URL(string: "https://app.romano-islam.de/index.html#home")!
    private static let appHosts: Set<String> = ["app.romano-islam.de", "www.romano-islam.de", "romano-islam.de"]
    private static let readerPaths: Set<String> = [
        "/", "/index.html", "/hadisja.html", "/taberi/historija.html",
        "/tefsirja.html", "/enciklopedia.html", "/e_knjige.html"
    ]
    private let green = UIColor(red: 5 / 255, green: 37 / 255, blue: 27 / 255, alpha: 1)
    private let bookmarksKey = "romano.savedPages"
    private var failedRequest: URLRequest?

    private lazy var webView: WKWebView = {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.websiteDataStore = .default()
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = self
        view.uiDelegate = self
        view.allowsBackForwardNavigationGestures = true
        view.isOpaque = false
        return view
    }()

    private lazy var retryButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Pokušaj ponovo"
        let button = UIButton(configuration: config)
        button.addTarget(self, action: #selector(retry), for: .touchUpInside)
        button.isHidden = true
        return button
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Romano Islam"
        view.backgroundColor = green
        navigationController?.navigationBar.barStyle = .black
        navigationController?.navigationBar.barTintColor = green
        navigationController?.navigationBar.isTranslucent = false
        navigationController?.navigationBar.tintColor = .systemYellow

        let menu = UIBarButtonItem(
            image: UIImage(systemName: "ellipsis.circle"),
            style: .plain, target: self, action: #selector(showReaderMenu)
        )
        menu.accessibilityLabel = "Opcije čitanja"
        navigationItem.rightBarButtonItem = menu

        webView.backgroundColor = green
        view.addSubview(webView)
        view.addSubview(retryButton)
        webView.translatesAutoresizingMaskIntoConstraints = false
        retryButton.translatesAutoresizingMaskIntoConstraints = false
        let area = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: area.topAnchor),
            webView.bottomAnchor.constraint(equalTo: area.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: area.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: area.trailingAnchor),
            retryButton.centerXAnchor.constraint(equalTo: area.centerXAnchor),
            retryButton.centerYAnchor.constraint(equalTo: area.centerYAnchor)
        ])
        webView.load(URLRequest(url: Self.home))
    }

    private var bookmarks: [String] {
        get { UserDefaults.standard.stringArray(forKey: bookmarksKey) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: bookmarksKey) }
    }

    private var currentReaderURL: URL? {
        guard let url = webView.url, let host = url.host, Self.appHosts.contains(host),
              Self.readerPaths.contains(url.path),
              var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let allowedKeys: Set<String> = ["section", "book", "page", "sura", "ayah", "verse", "lang"]
        let readerQuery = parts.queryItems?.filter { allowedKeys.contains($0.name) } ?? []
        parts.queryItems = readerQuery.isEmpty ? nil : readerQuery
        if let fragment = parts.fragment,
           fragment.range(of: #"^[a-zA-Z0-9_:/.-]{1,80}$"#, options: .regularExpression) == nil {
            parts.fragment = nil
        }
        return parts.url
    }

    @objc private func showReaderMenu() {
        let menu = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        if webView.canGoBack {
            menu.addAction(UIAlertAction(title: "Nazad", style: .default) { _ in self.webView.goBack() })
        }
        menu.addAction(UIAlertAction(title: "Početna strana", style: .default) { _ in
            self.webView.load(URLRequest(url: Self.home))
        })
        if let url = currentReaderURL {
            let saved = bookmarks.contains(url.absoluteString)
            menu.addAction(UIAlertAction(title: saved ? "Ukloni oznaku" : "Sačuvaj oznaku", style: .default) { _ in
                if saved {
                    self.bookmarks.removeAll { $0 == url.absoluteString }
                } else {
                    self.bookmarks = Array(([url.absoluteString] + self.bookmarks).prefix(20))
                }
            })
            menu.addAction(UIAlertAction(title: "Podijeli stranicu", style: .default) { _ in
                let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                sheet.popoverPresentationController?.barButtonItem = self.navigationItem.rightBarButtonItem
                self.present(sheet, animated: true)
            })
        }
        if !bookmarks.isEmpty {
            menu.addAction(UIAlertAction(title: "Sačuvane oznake", style: .default) { _ in self.showBookmarks() })
        }
        menu.addAction(UIAlertAction(title: "Zatvori", style: .cancel))
        menu.popoverPresentationController?.barButtonItem = navigationItem.rightBarButtonItem
        present(menu, animated: true)
    }

    private func showBookmarks() {
        let menu = UIAlertController(title: "Sačuvane oznake", message: nil, preferredStyle: .actionSheet)
        for value in bookmarks {
            guard let url = URL(string: value) else { continue }
            let label = url.absoluteString.replacingOccurrences(of: "https://", with: "")
            menu.addAction(UIAlertAction(title: label, style: .default) { _ in
                self.webView.load(URLRequest(url: url))
            })
        }
        menu.addAction(UIAlertAction(title: "Zatvori", style: .cancel))
        menu.popoverPresentationController?.barButtonItem = navigationItem.rightBarButtonItem
        present(menu, animated: true)
    }

    @objc private func retry() {
        retryButton.isHidden = true
        webView.load(failedRequest ?? URLRequest(url: Self.home))
    }

    func webView(
        _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = action.request.url else {
            decisionHandler(.cancel)
            return
        }
        if action.targetFrame?.isMainFrame == false {
            decisionHandler(.allow)
            return
        }
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let isCheckout = url.host == "checkout.stripe.com" || query.contains {
            ($0.name == "egani" || $0.name == "vip") && $0.value == "checkout" ||
            $0.name == "egani_checkout"
        }
        if isCheckout {
            decisionHandler(.cancel)
            let notice = UIAlertController(title: "TestFlight", message: "Plaćanje nije uključeno u ovoj probnoj verziji.", preferredStyle: .alert)
            notice.addAction(UIAlertAction(title: "U redu", style: .default))
            if presentedViewController == nil { present(notice, animated: true) }
            return
        }
        if url.scheme == "https", let host = url.host, Self.appHosts.contains(host), url.port == nil {
            if action.targetFrame == nil {
                decisionHandler(.cancel)
                webView.load(action.request)
            } else {
                failedRequest = action.request
                decisionHandler(.allow)
            }
            return
        }
        decisionHandler(.cancel)
        guard action.navigationType == .linkActivated else { return }
        if url.scheme == "https" {
            present(SFSafariViewController(url: url), animated: true)
        } else if url.scheme == "mailto" || url.scheme == "tel" {
            UIApplication.shared.open(url)
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        retryButton.isHidden = true
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showRetry(for: error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        showRetry(for: error)
    }

    private func showRetry(for error: Error) {
        let value = error as NSError
        if value.domain == NSURLErrorDomain && value.code == NSURLErrorCancelled { return }
        retryButton.isHidden = false
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        retryButton.isHidden = false
    }
}
