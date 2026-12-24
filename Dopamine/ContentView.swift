import SwiftUI
import WebKit

struct ContentView: View {
    @AppStorage("dopamine_server_url") private var savedURL: String = ""
    @State private var inputURL: String = ""
    @State private var showSetup: Bool = false
    @State private var testStatus: String = ""
    @State private var testIsError: Bool = false
    @State private var isTesting: Bool = false
    @State private var webReloadToken: UUID = UUID()
    @State private var webError: String? = nil

    private var activeURL: URL? {
        guard !savedURL.isEmpty else { return nil }
        return URL(string: normalizeAddress(savedURL))
    }

    var body: some View {
        ZStack {
            Color(red: 15/255, green: 18/255, blue: 22/255)
                .ignoresSafeArea()

            if showSetup || activeURL == nil {
                setupView
            } else if let url = activeURL {
                ZStack(alignment: .topLeading) {
                    DopamineWebView(
                        url: url,
                        reloadToken: webReloadToken,
                        onError: { errMsg in
                            webError = errMsg
                        },
                        onSuccess: {
                            webError = nil
                        }
                    )
                    .ignoresSafeArea(edges: .bottom)

                    if let err = webError {
                        errorOverlay(message: err)
                    }

                    HStack(spacing: 8) {
                        Button {
                            webError = nil
                            webReloadToken = UUID()
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(9)
                                .background(Color.black.opacity(0.55))
                                .clipShape(Circle())
                        }

                        Button {
                            inputURL = savedURL
                            testStatus = ""
                            showSetup = true
                        } label: {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(9)
                                .background(Color.black.opacity(0.55))
                                .clipShape(Circle())
                        }
                    }
                    .padding(.top, 8)
                    .padding(.leading, 12)
                }
            }
        }
        .onAppear {
            inputURL = savedURL.isEmpty ? "192.168.0.238" : savedURL
            if savedURL.isEmpty {
                showSetup = true
            }
        }
    }

    private var setupView: some View {
        ScrollView {
            VStack(spacing: 22) {
                Spacer(minLength: 36)

                ZStack {
                    Circle()
                        .fill(Color(red: 16/255, green: 185/255, blue: 129/255).opacity(0.18))
                        .frame(width: 92, height: 92)
                    Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 40))
                        .foregroundColor(Color(red: 16/255, green: 185/255, blue: 129/255))
                }

                VStack(spacing: 6) {
                    Text("دوبامين — تحكم الآيفون")
                        .font(.title2.bold())
                        .foregroundColor(.white)
                    Text("اربط التطبيق بحاسبة الكاشير على نفس الواي فاي")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("عنوان أو IP حاسبة الكاشير")
                        .font(.footnote.bold())
                        .foregroundColor(.gray)

                    TextField("192.168.0.238", text: $inputURL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .environment(\.layoutDirection, .leftToRight)
                        .padding(14)
                        .background(Color(red: 23/255, green: 27/255, blue: 34/255))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.white.opacity(0.12), lineWidth: 1)
                        )
                        .cornerRadius(12)
                        .foregroundColor(.white)

                    Text("مثال: 192.168.0.238 (يضيف المنفذ 8787 تلقائياً)")
                        .font(.caption)
                        .foregroundColor(.gray)
                }

                if !testStatus.isEmpty {
                    Text(testStatus)
                        .font(.footnote.weight(.medium))
                        .foregroundColor(testIsError ? .red : Color(red: 52/255, green: 211/255, blue: 153/255))
                        .multilineTextAlignment(.center)
                        .padding(12)
                        .frame(maxWidth: .infinity)
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(10)
                }

                VStack(spacing: 12) {
                    Button {
                        let normalized = normalizeAddress(inputURL)
                        savedURL = normalized
                        inputURL = normalized
                        webError = nil
                        showSetup = false
                        webReloadToken = UUID()
                    } label: {
                        Text("اتصال وفتح النظام")
                            .font(.headline)
                            .foregroundColor(Color(red: 6/255, green: 33/255, blue: 24/255))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(Color(red: 16/255, green: 185/255, blue: 129/255))
                            .cornerRadius(12)
                    }
                    .disabled(inputURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Button {
                        testConnection()
                    } label: {
                        HStack {
                            if isTesting {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(isTesting ? "جاري الفحص..." : "فحص الاتصال بالكاشير")
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Color(red: 31/255, green: 37/255, blue: 48/255))
                        .cornerRadius(12)
                    }
                    .disabled(isTesting || inputURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    if activeURL != nil {
                        Button("رجوع") {
                            showSetup = false
                        }
                        .font(.subheadline)
                        .foregroundColor(.gray)
                        .padding(.top, 4)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("ملاحظات سريعة:")
                        .font(.footnote.bold())
                        .foregroundColor(.white.opacity(0.85))
                    Text("• تأكد من تشغيل Dopamine-Phone.bat على حاسبة الكاشير.")
                    Text("• تأكد أن الآيفون على نفس شبكة الواي فاي.")
                    Text("• عند الدخول أول مرة اكتب رمز PIN (الافتراضي 1234).")
                }
                .font(.caption)
                .foregroundColor(.gray)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color.white.opacity(0.04))
                .cornerRadius(12)

                Spacer()
            }
            .padding(.horizontal, 22)
        }
    }

    private func errorOverlay(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 44))
                .foregroundColor(.orange)
            Text("تعذر الاتصال بحاسبة الكاشير")
                .font(.headline)
                .foregroundColor(.white)
            Text(message)
                .font(.footnote)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            HStack(spacing: 12) {
                Button("إعادة المحاولة") {
                    webError = nil
                    webReloadToken = UUID()
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Color(red: 16/255, green: 185/255, blue: 129/255))
                .foregroundColor(.black)
                .cornerRadius(10)

                Button("تغيير العنوان") {
                    inputURL = savedURL
                    showSetup = true
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Color(red: 31/255, green: 37/255, blue: 48/255))
                .foregroundColor(.white)
                .cornerRadius(10)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 15/255, green: 18/255, blue: 22/255).opacity(0.96))
    }

    private func normalizeAddress(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return "" }
        if !s.lowercased().hasPrefix("http://") && !s.lowercased().hasPrefix("https://") {
            s = "http://" + s
        }
        if let u = URL(string: s), u.port == nil {
            var comps = URLComponents(url: u, resolvingAgainstBaseURL: false)
            comps?.port = 8787
            if let out = comps?.string {
                s = out
            }
        }
        while s.hasSuffix("/") {
            s.removeLast()
        }
        return s
    }

    private func testConnection() {
        let base = normalizeAddress(inputURL)
        guard let url = URL(string: base + "/api/health") else {
            testIsError = true
            testStatus = "الرابط غير صالح"
            return
        }
        isTesting = true
        testStatus = ""
        var req = URLRequest(url: url, timeoutInterval: 4)
        req.cachePolicy = .reloadIgnoringLocalCacheData
        URLSession.shared.dataTask(with: req) { data, resp, err in
            DispatchQueue.main.async {
                isTesting = false
                if let err = err {
                    testIsError = true
                    testStatus = "فشل الاتصال: \(err.localizedDescription)"
                    return
                }
                if let http = resp as? HTTPURLResponse {
                    if http.statusCode == 200 || http.statusCode == 401 {
                        testIsError = false
                        testStatus = "تم الاتصال بحاسبة الكاشير بنجاح! اضغط «اتصال وفتح النظام»."
                    } else {
                        testIsError = true
                        testStatus = "استجابة غير متوقعة (كود \(http.statusCode))"
                    }
                }
            }
        }.resume()
    }
}

struct DopamineWebView: UIViewRepresentable {
    let url: URL
    let reloadToken: UUID
    let onError: (String) -> Void
    let onSuccess: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onError: onError, onSuccess: onSuccess)
    }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()
        cfg.allowsInlineMediaPlayback = true

        let web = WKWebView(frame: .zero, configuration: cfg)
        web.navigationDelegate = context.coordinator
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 15/255, green: 18/255, blue: 22/255, alpha: 1)
        web.scrollView.backgroundColor = web.backgroundColor
        web.scrollView.bounces = true

        let refresh = UIRefreshControl()
        refresh.tintColor = UIColor(red: 16/255, green: 185/255, blue: 129/255, alpha: 1)
        refresh.addTarget(context.coordinator, action: #selector(Coordinator.handleRefresh(_:)), for: .valueChanged)
        web.scrollView.refreshControl = refresh
        context.coordinator.webView = web
        context.coordinator.lastToken = reloadToken
        context.coordinator.lastURL = url

        web.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        if context.coordinator.lastToken != reloadToken || context.coordinator.lastURL != url {
            context.coordinator.lastToken = reloadToken
            context.coordinator.lastURL = url
            web.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10))
        }
    }

    class Coordinator: NSObject, WKNavigationDelegate {
        weak var webView: WKWebView?
        var lastToken: UUID = UUID()
        var lastURL: URL?
        let onError: (String) -> Void
        let onSuccess: () -> Void

        init(onError: @escaping (String) -> Void, onSuccess: @escaping () -> Void) {
            self.onError = onError
            self.onSuccess = onSuccess
        }

        @objc func handleRefresh(_ sender: UIRefreshControl) {
            webView?.reload()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                sender.endRefreshing()
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            webView.scrollView.refreshControl?.endRefreshing()
            onSuccess()
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            webView.scrollView.refreshControl?.endRefreshing()
            onError("تأكد من تشغيل Dopamine-Phone.bat على حاسبة الكاشير ومن اتصال الآيفون بنفس الواي فاي.\n(\(error.localizedDescription))")
        }
    }
}
