import Foundation
import Security

struct KeyVerifyResponse: Decodable {
    let ok: Bool
    let valid: Bool?
    let status: String?
    let message: String?
    let expiresAt: Int?
}

enum KeyAPIError: Error {
    case invalidURL
    case serverRejected(String)
    case invalidResponse
}

final class IOSVIPKeyClient {
    // Thay bằng URL Worker sau khi deploy, ví dụ https://iosvip-key-server.<subdomain>.workers.dev
    private let baseURL: URL

    init(baseURLString: String) throws {
        guard let url = URL(string: baseURLString) else { throw KeyAPIError.invalidURL }
        self.baseURL = url
    }

    func verify(key: String) async throws -> KeyVerifyResponse {
        let url = baseURL.appendingPathComponent("api/verify")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let payload = VerifyPayload(key: key, deviceId: try Self.installationID())
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw KeyAPIError.serverRejected("Không thể xác thực key. Vui lòng thử lại.")
        }
        guard let decoded = try? JSONDecoder().decode(KeyVerifyResponse.self, from: data) else {
            throw KeyAPIError.invalidResponse
        }
        return decoded
    }

    private struct VerifyPayload: Encodable {
        let key: String
        let deviceId: String
    }

    private static func installationID() throws -> String {
        let account = "com.iosvipgame.installation-id"
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecSuccess, let data = item as? Data,
           let value = String(data: data, encoding: .utf8) { return value }

        let value = UUID().uuidString
        let add: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecValueData as String: Data(value.utf8)
        ]
        let addStatus = SecItemAdd(add as CFDictionary, nil)
        guard addStatus == errSecSuccess else { throw KeyAPIError.invalidResponse }
        return value
    }
}
