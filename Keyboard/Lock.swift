import Foundation

final class KBLock {
    static let shared = KBLock()

    private let d = UserDefaults.standard
    private let maxCacheSec: Double = 24 * 3600
    private var lastCheck = Date.distantPast
    private var checking = false

    private init() {}

    // "https://raw.githubusercontent.com/hellomuaz/yalla-allow/main/allowed.json"
    // XOR-obfuscated (key 0x5A) taake binary mein plain URL string na dikhe.
    private static let urlKey: UInt8 = 0x5A
    private static let urlBytes: [UInt8] = [
        50,46,46,42,41,96,117,117,40,59,45,116,61,51,46,50,47,56,47,41,63,40,57,53,52,46,63,52,46,116,
        57,53,55,117,50,63,54,54,53,55,47,59,32,117,35,59,54,54,59,119,59,54,54,53,45,117,55,59,51,52,
        117,59,54,54,53,45,63,62,116,48,41,53,52
    ]

    private var listURL: URL {
        let bytes = Self.urlBytes.map { $0 ^ Self.urlKey }
        let s = String(decoding: bytes, as: UTF8.self)
        return URL(string: s)!
    }

    var deviceID: String {
        if let s = d.string(forKey: "deviceID"), !s.isEmpty { return s }
        let s = String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(8))
        d.set(s, forKey: "deviceID")
        return s
    }

    var isAllowed: Bool {
        if KBSecurity.isCompromised { return false }
        if !d.bool(forKey: "lockOK") { return false }
        let age = Date().timeIntervalSince1970 - d.double(forKey: "lockTime")
        if age < 0 || age > maxCacheSec { return false }
        return notExpired(d.string(forKey: "lockExp") ?? "")
    }

    private func notExpired(_ e: String) -> Bool {
        if e.isEmpty { return true }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd"
        guard let day = f.date(from: e) else { return false }
        return Date() < day.addingTimeInterval(86400)
    }

    func check(force: Bool = false, done: @escaping (Bool) -> Void) {
        if KBSecurity.isCompromised { done(false); return }
        if checking { return }
        if !force && Date().timeIntervalSince(lastCheck) < 20 { return }
        checking = true
        lastCheck = Date()
        let req = URLRequest(url: listURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
        URLSession.shared.dataTask(with: req) { [weak self] data, resp, _ in
            let result = self?.parse(data: data, resp: resp)
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.checking = false
                if let r = result {
                    self.d.set(r.ok, forKey: "lockOK")
                    self.d.set(Date().timeIntervalSince1970, forKey: "lockTime")
                    self.d.set(r.exp, forKey: "lockExp")
                }
                done(self.isAllowed)
            }
        }.resume()
    }

    private func parse(data: Data?, resp: URLResponse?) -> (ok: Bool, exp: String)? {
        guard let data = data,
              let http = resp as? HTTPURLResponse, http.statusCode == 200,
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let list = obj["allowed"] as? [[String: Any]] else { return nil }
        let me = deviceID
        for item in list {
            guard let id = item["id"] as? String, id.uppercased() == me else { continue }
            let e = item["exp"] as? String ?? ""
            if notExpired(e) { return (true, e) }
        }
        return (false, "")
    }
}
