import UIKit
import WebKit
import AVFoundation

final class WebViewController: UIViewController, WKUIDelegate, WKNavigationDelegate, WKScriptMessageHandler {
    private var webView: WKWebView!
    private var localServer: LocalWebServer?

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 11.0 / 255.0, green: 17.0 / 255.0, blue: 32.0 / 255.0, alpha: 1.0)

        let contentController = WKUserContentController()
        contentController.add(self, name: "nativeHttp")

        let config = WKWebViewConfiguration()
        config.userContentController = contentController
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.isOpaque = false
        webView.backgroundColor = view.backgroundColor
        webView.scrollView.backgroundColor = view.backgroundColor
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.uiDelegate = self
        webView.navigationDelegate = self
        view.addSubview(webView)

        AVAudioSession.sharedInstance().requestRecordPermission { _ in }
        bootBundledWebApp()
    }

    private func bootBundledWebApp() {
        guard let htmlURL = Bundle.main.url(forResource: "index", withExtension: "html"),
              let htmlString = try? String(contentsOf: htmlURL, encoding: .utf8) else {
            webView.loadHTMLString("<html><body style='background:#0b1120;color:#fff;padding:40px'>Missing index.html</body></html>", baseURL: nil)
            return
        }

        let server = LocalWebServer(htmlString: htmlString)
        self.localServer = server
        server.start { [weak self] port in
            if let url = URL(string: "http://localhost:\(port)/") {
                self?.webView.load(URLRequest(url: url))
            }
        }
    }

    @available(iOS 15.0, *)
    func webView(
        _ webView: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) {
        if origin.host == "localhost" || origin.host == "127.0.0.1" {
            decisionHandler(.grant)
        } else {
            decisionHandler(.prompt)
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "nativeHttp",
              let body = message.body as? [String: Any],
              let reqId = body["id"] as? String,
              let urlStr = body["url"] as? String,
              let url = URL(string: urlStr) else {
            return
        }

        let method = (body["method"] as? String) ?? "POST"
        let headers = (body["headers"] as? [String: String]) ?? [:]
        let isMultipart = (body["isMultipart"] as? Bool) ?? false

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 30
        for (k, v) in headers {
            request.setValue(v, forHTTPHeaderField: k)
        }

        if isMultipart {
            let sdp = (body["sdp"] as? String) ?? ""
            let sessionJson = (body["session"] as? String) ?? "{}"
            let boundary = "Boundary-\(UUID().uuidString)"
            request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

            var formData = Data()
            formData.append(Data("--\(boundary)\r\n".utf8))
            formData.append(Data("Content-Disposition: form-data; name=\"sdp\"\r\n".utf8))
            formData.append(Data("Content-Type: application/sdp\r\n\r\n".utf8))
            formData.append(Data(sdp.utf8))
            formData.append(Data("\r\n--\(boundary)\r\n".utf8))
            formData.append(Data("Content-Disposition: form-data; name=\"session\"\r\n".utf8))
            formData.append(Data("Content-Type: application/json\r\n\r\n".utf8))
            formData.append(Data(sessionJson.utf8))
            formData.append(Data("\r\n--\(boundary)--\r\n".utf8))
            request.httpBody = formData
        } else if let rawBody = body["body"] as? String {
            request.httpBody = Data(rawBody.utf8)
        }

        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            let respText: String
            if let error = error {
                respText = error.localizedDescription
            } else if let data = data {
                respText = String(data: data, encoding: .utf8) ?? ""
            } else {
                respText = ""
            }
            let b64 = Data(respText.utf8).base64EncodedString()
            let hasErr = (error != nil) ? "true" : "false"
            DispatchQueue.main.async {
                let js = "window.__resolveNativeHttp && window.__resolveNativeHttp('\(reqId)', \(statusCode), '\(b64)', \(hasErr));"
                self?.webView.evaluateJavaScript(js, completionHandler: nil)
            }
        }.resume()
    }
}
