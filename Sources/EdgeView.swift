import SwiftUI
import WebKit

@MainActor
final class BrowserModel: ObservableObject {
    @Published var addressText = ""
    @Published var pageTitle = "新しいタブ"
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    var addressFocused = false

    let webView: WKWebView

    init() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        webView = WKWebView(frame: .zero, configuration: config)
        // デスクトップ版サイトを表示する
        webView.customUserAgent =
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 " +
            "(KHTML, like Gecko) Version/17.4 Safari/605.1.15"
        webView.allowsBackForwardNavigationGestures = true
    }

    func loadHome() {
        load(URL(string: "https://www.bing.com")!)
    }

    func load(_ url: URL) {
        webView.load(URLRequest(url: url))
    }

    func submitAddress() {
        let text = addressText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        if text.contains("://"), let url = URL(string: text) {
            load(url)
        } else if text.contains("."), !text.contains(" "),
                  let url = URL(string: "https://" + text) {
            load(url)
        } else {
            let query = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? text
            if let url = URL(string: "https://www.bing.com/search?q=" + query) {
                load(url)
            }
        }
    }

    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }
    func reload() { webView.reload() }
    func stop() { webView.stopLoading() }
}

struct WebViewRepresentable: UIViewRepresentable {
    let model: BrowserModel

    func makeUIView(context: Context) -> WKWebView {
        model.webView.navigationDelegate = context.coordinator
        if model.webView.url == nil {
            model.loadHome()
        }
        return model.webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model)
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        let model: BrowserModel

        init(model: BrowserModel) {
            self.model = model
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            Task { @MainActor in
                model.isLoading = true
                sync(webView)
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task { @MainActor in
                model.isLoading = false
                sync(webView)
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in
                model.isLoading = false
                sync(webView)
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in
                model.isLoading = false
                sync(webView)
            }
        }

        @MainActor
        private func sync(_ webView: WKWebView) {
            model.canGoBack = webView.canGoBack
            model.canGoForward = webView.canGoForward
            if let title = webView.title, !title.isEmpty {
                model.pageTitle = title
            }
            if !model.addressFocused, let url = webView.url {
                model.addressText = url.absoluteString
            }
        }
    }
}

struct EdgeView: View {
    @StateObject private var model = BrowserModel()
    @FocusState private var addressFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // タブバー
            HStack(spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: "globe")
                        .font(.caption)
                        .foregroundStyle(Color(red: 0.05, green: 0.45, blue: 0.75))
                    Text(model.pageTitle)
                        .font(.caption)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: "xmark")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .frame(width: 220, height: 32)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 8))

                Button {
                    model.loadHome()
                } label: {
                    Image(systemName: "plus")
                        .font(.caption)
                        .foregroundStyle(.primary)
                        .frame(width: 28, height: 28)
                }
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.top, 4)
            .background(Color(red: 0.92, green: 0.94, blue: 0.97))

            // ツールバー
            HStack(spacing: 2) {
                toolbarButton("chevron.left", enabled: model.canGoBack) { model.goBack() }
                toolbarButton("chevron.right", enabled: model.canGoForward) { model.goForward() }
                toolbarButton(model.isLoading ? "xmark" : "arrow.clockwise", enabled: true) {
                    if model.isLoading { model.stop() } else { model.reload() }
                }
                toolbarButton("house", enabled: true) { model.loadHome() }

                HStack(spacing: 6) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    TextField("検索または Web アドレスを入力", text: $model.addressText)
                        .textFieldStyle(.plain)
                        .font(.callout)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .keyboardType(.webSearch)
                        .focused($addressFocused)
                        .onSubmit { model.submitAddress() }
                }
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(Color(red: 0.95, green: 0.96, blue: 0.98))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(addressFocused ? Color.blue : Color.clear, lineWidth: 1.5)
                )
                .padding(.horizontal, 6)

                toolbarButton("star", enabled: true) {}
                toolbarButton("ellipsis", enabled: true) {}
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(Color.white)

            if model.isLoading {
                ProgressView()
                    .progressViewStyle(.linear)
                    .tint(Color(red: 0.05, green: 0.45, blue: 0.75))
            }

            WebViewRepresentable(model: model)
        }
        .background(Color.white)
        .onChange(of: addressFocused) { _, focused in
            model.addressFocused = focused
        }
    }

    private func toolbarButton(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.callout)
                .foregroundStyle(enabled ? Color.primary : Color.secondary.opacity(0.5))
                .frame(width: 34, height: 32)
        }
        .disabled(!enabled)
    }
}
