import SafariServices
import UIKit
import WebKit

/// The whole app: the bundled site in a full screen web view, with the phone's own video features switched on.
final class WebViewController: UIViewController {
    static let background = UIColor(red: 11 / 255, green: 9 / 255, blue: 10 / 255, alpha: 1)
    static let accent = UIColor(red: 217 / 255, green: 57 / 255, blue: 95 / 255, alpha: 1)

    private static let pageKey = "kc.lastPage"
    private static let pages: Set<String> = ["index.html", "bd.html", "ar.html", "en.html"]

    private var webView: WKWebView!

    /// A channel is playing: keep the screen awake.
    private var playing = false {
        didSet { UIApplication.shared.isIdleTimerDisabled = playing }
    }

    /// The player is in full screen: hide the status bar and turn to landscape.
    private var fullScreen = false {
        didSet {
            guard fullScreen != oldValue else { return }
            setNeedsStatusBarAppearanceUpdate()
            setNeedsUpdateOfHomeIndicatorAutoHidden()
            turn(toLandscape: fullScreen)
        }
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override var prefersStatusBarHidden: Bool { fullScreen }
    override var prefersHomeIndicatorAutoHidden: Bool { fullScreen }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        UIDevice.current.userInterfaceIdiom == .pad ? .all : AppDelegate.orientations
    }

    override func loadView() {
        let config = WKWebViewConfiguration()
        if let root = Bundle.main.url(forResource: "Web", withExtension: nil) {
            config.setURLSchemeHandler(BundleSchemeHandler(root: root), forURLScheme: BundleSchemeHandler.scheme)
        }
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsPictureInPictureMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.websiteDataStore = .default()
        // look like Safari to stream servers
        config.applicationNameForUserAgent = "Version/18.0 Mobile/15E148 Safari/604.1"

        let content = WKUserContentController()
        content.addUserScript(WKUserScript(source: Self.bootScript, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        content.add(ScriptBridge(owner: self), name: "kc")
        config.userContentController = content

        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = Self.background
        web.scrollView.backgroundColor = Self.background
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.allowsBackForwardNavigationGestures = false
        web.allowsLinkPreview = false
        web.navigationDelegate = self
        web.uiDelegate = self
        if #available(iOS 16.4, *) {
            web.isInspectable = true
        }
        webView = web
        view = web
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Self.background
        webView.load(URLRequest(url: startURL()))
    }

    /// Open the language the person used last time (Sorani the first time).
    private func startURL() -> URL {
        var page = UserDefaults.standard.string(forKey: Self.pageKey) ?? "index.html"
        if !Self.pages.contains(page) {
            page = "index.html"
        }
        return URL(string: "\(BundleSchemeHandler.scheme)://\(BundleSchemeHandler.host)/\(page)")!
    }

    /// Messages from the page: {playing: Bool} and {fs: Bool}.
    func handle(_ body: Any) {
        guard let message = body as? [String: Any] else { return }
        if let value = message["playing"] as? Bool {
            playing = value
        }
        if let value = message["fs"] as? Bool {
            fullScreen = value
        }
    }

    // MARK: - turning the screen for full screen video

    private func turn(toLandscape landscape: Bool) {
        guard UIDevice.current.userInterfaceIdiom == .phone else { return }
        AppDelegate.orientations = landscape ? .landscape : .portrait
        rotate(to: landscape ? .landscapeRight : .portrait)
        if !landscape {
            // after turning back upright the phone may turn freely again
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                guard let self = self, !self.fullScreen else { return }
                AppDelegate.orientations = .allButUpsideDown
                self.refreshOrientations()
            }
        }
    }

    private func rotate(to orientation: UIInterfaceOrientation) {
        if #available(iOS 16.0, *) {
            setNeedsUpdateOfSupportedInterfaceOrientations()
            let scene = view.window?.windowScene
                ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
            let mask: UIInterfaceOrientationMask = orientation.isLandscape ? .landscape : .portrait
            scene?.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { _ in }
        } else {
            UIDevice.current.setValue(orientation.rawValue, forKey: "orientation")
            UIViewController.attemptRotationToDeviceOrientation()
        }
    }

    private func refreshOrientations() {
        if #available(iOS 16.0, *) {
            setNeedsUpdateOfSupportedInterfaceOrientations()
        } else {
            UIViewController.attemptRotationToDeviceOrientation()
        }
    }

    // MARK: - links that leave the app

    fileprivate func openOutside(_ url: URL) {
        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "http" || scheme == "https" {
            let safari = SFSafariViewController(url: url)
            safari.preferredControlTintColor = Self.accent
            present(safari, animated: true)
        } else {
            UIApplication.shared.open(url)
        }
    }

    /// Runs before the site's own code: tells the site it is inside the app and reports playback and full screen.
    private static let bootScript = """
    (function () {
      window.KC_APP = 'ios';
      try { var k = 'kc.a2hs.v1'; if (!localStorage.getItem(k)) localStorage.setItem(k, JSON.stringify({ done: 1 })); } catch (e) {}
      function post(m) { try { window.webkit.messageHandlers.kc.postMessage(m); } catch (e) {} }

      var playing = false;
      function media() {
        var list = document.querySelectorAll('video'), now = false;
        for (var i = 0; i < list.length; i++) { if (!list[i].paused && !list[i].ended) now = true; }
        if (now !== playing) { playing = now; post({ playing: now }); }
      }
      ['play', 'playing', 'pause', 'ended', 'emptied'].forEach(function (t) { document.addEventListener(t, media, true); });

      var full = false;
      function fullScreen() {
        var pv = document.getElementById('pv');
        var now = !!(pv && pv.classList.contains('pfs')) || !!(document.fullscreenElement || document.webkitFullscreenElement);
        if (now !== full) { full = now; post({ fs: now }); }
      }
      document.addEventListener('DOMContentLoaded', function () {
        var pv = document.getElementById('pv');
        if (pv) new MutationObserver(fullScreen).observe(pv, { attributes: true, attributeFilter: ['class'] });
        fullScreen();
      });
      document.addEventListener('fullscreenchange', fullScreen);
      document.addEventListener('webkitfullscreenchange', fullScreen);
    })();
    """
}

// MARK: - page navigation

extension WebViewController: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }
        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == BundleSchemeHandler.scheme || scheme == "about" || scheme == "blob" || scheme == "data" {
            decisionHandler(.allow)
            return
        }
        // a channel's own web site, mail and phone links open outside the app
        if navigationAction.targetFrame?.isMainFrame ?? true {
            openOutside(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            openOutside(url)
        }
        return nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let page = webView.url?.lastPathComponent, Self.pages.contains(page) {
            UserDefaults.standard.set(page, forKey: Self.pageKey)
        }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        present(alert, animated: true)
    }
}

/// Passes page messages to the controller without keeping it alive.
private final class ScriptBridge: NSObject, WKScriptMessageHandler {
    weak var owner: WebViewController?

    init(owner: WebViewController) {
        self.owner = owner
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        owner?.handle(message.body)
    }
}
