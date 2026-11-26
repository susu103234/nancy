import Foundation
import NancyCore
import Security

final class KeychainSecretStore: @unchecked Sendable {
    private let service = "ai.nancy.ios.secrets"
    private let apiKeyAccount = "siliconflow.apikey"
    private let defaults: UserDefaults
    private let baseURLKey = "nancy.llm.baseURL"
    private let modelKey = "nancy.llm.model"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadConfiguration() -> SiliconFlowConfiguration {
        let savedBase = defaults.string(forKey: baseURLKey) ?? SiliconFlowConfiguration.defaultBaseURL
        let savedModel = defaults.string(forKey: modelKey) ?? SiliconFlowConfiguration.defaultModel
        let key = loadAPIKey()
        return SiliconFlowConfiguration(
            baseURL: savedBase,
            model: savedModel,
            apiKey: key
        )
    }

    func saveConfiguration(_ config: SiliconFlowConfiguration) {
        defaults.set(config.baseURL, forKey: baseURLKey)
        defaults.set(config.model, forKey: modelKey)
        saveAPIKey(config.apiKey)
    }

    func loadAPIKey() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: apiKeyAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecSuccess,
           let data = item as? Data,
           let value = String(data: data, encoding: .utf8),
           !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        {
            return value
        }

        #if DEBUG
        if let envKey = ProcessInfo.processInfo.environment["NANCY_SILICONFLOW_KEY"],
           !envKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        {
            return envKey.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        #endif

        return ""
    }

    func saveAPIKey(_ apiKey: String) {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: apiKeyAccount,
        ]
        SecItemDelete(deleteQuery as CFDictionary)

        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else {
            return
        }

        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: apiKeyAccount,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: data,
        ]
        SecItemAdd(addQuery as CFDictionary, nil)
    }
}
