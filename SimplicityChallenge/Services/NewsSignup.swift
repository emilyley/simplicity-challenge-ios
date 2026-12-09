import Foundation

/// "Get Simplified news + launch perks": adds the email to Simplified's list.
///
/// Hookup is behind keys in AppConfig (Klaviyo's PUBLIC site key + list id; no private key
/// ships in the app). Until they're filled in, the email waits on the phone and is sent
/// on a later launch once a build with the keys is installed.
enum NewsSignup {
    private static let pendingKey = "newsSignupPendingEmail"
    /// The email they signed up with (Settings shows "Signed up" once set).
    static let signedUpKey = "newsSignupEmail"

    static var isHookedUp: Bool {
        !AppConfig.klaviyoPublicKey.isEmpty && !AppConfig.klaviyoListID.isEmpty
    }

    static func isValid(_ email: String) -> Bool {
        let e = email.trimmingCharacters(in: .whitespaces)
        return e.range(of: #"^[^@\s]+@[^@\s]+\.[^@\s]{2,}$"#, options: .regularExpression) != nil
    }

    static func subscribe(_ email: String) {
        let e = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard isValid(e) else { return }
        UserDefaults.standard.set(e, forKey: pendingKey)
        UserDefaults.standard.set(e, forKey: signedUpKey)
        Task { await sendPending() }
    }

    /// Sends a waiting email (call on launch). Clears it once Klaviyo accepts it.
    static func sendPending() async {
        guard isHookedUp, let email = UserDefaults.standard.string(forKey: pendingKey) else { return }
        var parts = URLComponents(string: "https://a.klaviyo.com/client/subscriptions")!
        parts.queryItems = [URLQueryItem(name: "company_id", value: AppConfig.klaviyoPublicKey)]
        var req = URLRequest(url: parts.url!)
        req.httpMethod = "POST"
        req.setValue("application/vnd.api+json", forHTTPHeaderField: "Content-Type")
        req.setValue("2024-10-15", forHTTPHeaderField: "revision")
        let body: [String: Any] = ["data": [
            "type": "subscription",
            "attributes": [
                "custom_source": "Simplicity Challenge app",
                "profile": ["data": ["type": "profile", "attributes": [
                    "email": email,
                    // So Simplified can see and tag app sign-ups in Klaviyo (Emily, Dec 9).
                    "properties": ["Signup source": "Simplicity Challenge app", "Simplicity Challenge app": true],
                    "subscriptions": ["email": ["marketing": ["consent": "SUBSCRIBED"]]],
                ]]],
            ],
            "relationships": ["list": ["data": ["type": "list", "id": AppConfig.klaviyoListID]]],
        ]]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        guard let (_, response) = try? await URLSession.shared.data(for: req),
              let code = (response as? HTTPURLResponse)?.statusCode, (200..<300).contains(code) else { return }
        UserDefaults.standard.removeObject(forKey: pendingKey)
    }
}
