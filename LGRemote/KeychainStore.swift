import Foundation
import Security

/// Small wrapper over the iOS Keychain for values that must outlive the app
/// container. Unlike `UserDefaults`, Keychain items survive app deletion and
/// reinstall, so the TV pairing key doesn't get thrown away by a reinstall
/// (or by a TestFlight build expiring) and force the user to re-accept the
/// pairing prompt on the TV.
enum KeychainStore {

    /// Namespacing for our items so we never collide with other apps.
    private static let service = Bundle.main.bundleIdentifier ?? "com.majorcity.lgremote"

    private static func query(forKey key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
    }

    /// Reads a string, or nil if it isn't stored (or can't be read yet).
    static func string(forKey key: String) -> String? {
        var query = query(forKey: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }

        return String(data: data, encoding: .utf8)
    }

    /// Writes a string, replacing any existing value. Passing nil deletes it.
    static func set(_ value: String?, forKey key: String) {
        guard let value, let data = value.data(using: .utf8) else {
            remove(forKey: key)
            return
        }

        let query = query(forKey: key)
        // `AfterFirstUnlock` lets us reconnect on a foreground/background cycle
        // without requiring the device to be unlocked at that exact moment.
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var insert = query
            insert.merge(attributes) { current, _ in current }
            SecItemAdd(insert as CFDictionary, nil)
        }
    }

    /// Deletes a stored value, if present.
    static func remove(forKey key: String) {
        SecItemDelete(query(forKey: key) as CFDictionary)
    }
}
