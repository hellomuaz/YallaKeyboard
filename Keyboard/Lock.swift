import Foundation

final class KBLock {
    static let shared = KBLock()

    private let d = UserDefaults.standard
    private let listURL = URL(string: "https://raw.githubusercontent.com/hellomuaz/yalla-allow/main/allowed.json")!
    private let maxCacheSec: Double = 24 * 3600
    private var lastCheck = Date.distantPast
    private var checking = false

    private init() {}

    var deviceID: String {
        if let s = d.string(forKey: "deviceID"), !s.isEmpty { return s }
        let s = String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(8))
        d.set(s, forKey: "deviceID")
        return s
    }

    var isAllowed: Bool {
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
