import UIKit
import Capacitor

/// Capacitor host view controller: registers the in-app ShadowHealth plugin and
/// asks for Apple Health read access the first time the app is opened.
class ShadowBridgeViewController: CAPBridgeViewController {
    private static let askedKey = "shadowHealth.didRequestAuthOnFirstLaunch"

    override func capacitorDidLoad() {
        super.capacitorDidLoad()
        bridge?.registerPluginInstance(ShadowHealthPlugin())
        view.backgroundColor = UIColor(red: 7/255, green: 11/255, blue: 26/255, alpha: 1) // #070b1a
        webView?.isOpaque = false
        webView?.backgroundColor = view.backgroundColor
        webView?.scrollView.backgroundColor = view.backgroundColor
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: Self.askedKey) else { return }
        // Small delay so the web UI is visible behind the Health sheet.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            ShadowHealthPlugin.requestAuth { _, _ in
                defaults.set(true, forKey: Self.askedKey)
                // Let the web app know it can pull data now.
                DispatchQueue.main.async {
                    self.bridge?.triggerWindowJSEvent(eventName: "shadowhealth:authorized")
                }
            }
        }
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
}
