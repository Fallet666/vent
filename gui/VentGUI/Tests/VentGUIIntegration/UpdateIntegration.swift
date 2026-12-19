import Foundation

// Exercises the real URLSession/decoder boundary without contacting GitHub.
final class ReleaseProtocol: URLProtocol {
    static var respond: (URLRequest) -> (Int, Data) = { _ in (500, Data()) }
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let (status, data) = Self.respond(request)
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

enum UpdateIntegration {
    static func fixture(_ version: String, prerelease: Bool = false) -> [String: Any] {
        ["tag_name": version, "html_url": "https://github.com/Fallet666/vent/releases/tag/\(version)",
         "draft": false, "prerelease": prerelease,
         "assets": [["name": "Vent.dmg", "content_type": "application/octet-stream",
                     "browser_download_url": "https://github.com/Fallet666/vent/releases/download/\(version)/Vent.dmg"]]]
    }

    static func data(_ object: Any) -> Data { try! JSONSerialization.data(withJSONObject: object) }
    static func release(_ version: String, prerelease: Bool = false) -> GitHubRelease {
        try! JSONDecoder().decode(GitHubRelease.self, from: data(fixture(version, prerelease: prerelease)))
    }

    @MainActor static func run() async {
        let check = LifecycleIntegration.check
        let legacy = "program = /usr/local/bin/fanctld\npath = /Library/LaunchDaemons/com.fanctl.daemon.plist"
        check(!VentInstaller.matchesLegacyHelper(legacy + "\nstate = waiting"), "inactive legacy job is not running")
        check(VentInstaller.matchesLegacyHelper(legacy + "\nstate = running"), "running legacy job detected")
        check(!VentInstaller.matchesLegacyHelper("state = running\nprogram = /usr/local/bin/ventd"), "Vent is not legacy Fan Control")
        // Compile the actual request syntax without requesting privileges or running any command.
        let source = VentInstaller.authorizationSource("printf '%s' \"Vent's helper\"", prompt: "Vent — test")
        var compileError: NSDictionary?
        check(NSAppleScript(source: source)?.compileAndReturnError(&compileError) == true, "authorization request compiles")
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ReleaseProtocol.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }
        let stable = fixture("v1.3.7")
        let beta = fixture("v1.3.9-beta.2", prerelease: true)
        var requests: [String] = []
        ReleaseProtocol.respond = { request in
            requests.append(request.url!.absoluteString)
            if request.url!.path.hasSuffix("/latest") { return (200, data(stable)) }
            if request.url!.query?.contains("page=2") == true { return (200, data([beta])) }
            return (200, data(Array(repeating: stable, count: 100)))
        }
        do {
            let stableResult = try await ReleaseChecker.fetch(channel: .stable, session: session)
            check(stableResult?.tagName == "v1.3.7", "stable endpoint decoded")
            let betaResult = try await ReleaseChecker.fetch(channel: .beta, session: session)
            check(betaResult?.tagName == "v1.3.9-beta.2", "beta found on second page")
            check(requests.count == 3 && requests[0].hasSuffix("/latest") && requests[2].contains("page=2"), "correct endpoints and pagination")
            ReleaseProtocol.respond = { _ in (403, data(["message": "rate limited"])) }
            do {
                _ = try await ReleaseChecker.fetch(channel: .beta, session: session)
                check(false, "rate limit must fail")
            } catch { check(true, "rate limit rejected") }
            ReleaseProtocol.respond = { _ in (200, Data("invalid JSON".utf8)) }
            do {
                _ = try await ReleaseChecker.fetch(channel: .stable, session: session)
                check(false, "invalid JSON must fail")
            } catch { check(true, "invalid JSON rejected") }
            ReleaseProtocol.respond = { _ in (200, data(beta)) }
            do {
                _ = try await ReleaseChecker.fetch(channel: .stable, session: session)
                check(false, "unexpected prerelease from stable endpoint must fail")
            } catch { check(true, "unexpected stable response rejected") }
        } catch {
            check(false, "unexpected network fixture error: \(error)")
        }

        let defaults = UserDefaults.standard
        defaults.set(UpdateChannel.beta.rawValue, forKey: UpdateChannel.preferenceKey)
        defaults.set(true, forKey: VentDaemonManager.updateChecksEnabledKey)
        var pendingBeta: CheckedContinuation<GitHubRelease?, Error>?
        var fetched: [UpdateChannel] = []
        let manager = VentDaemonManager(startRefreshLoop: false, fetchRelease: { channel in
            fetched.append(channel)
            if channel == .beta {
                // Deliberately ignore cancellation to prove generation protection.
                return try await withCheckedThrowingContinuation { pendingBeta = $0 }
            }
            return release("v1.3.7")
        })
        manager.bundledVersion = "1.3.7"
        manager.checkForUpdates(manual: true)
        await LifecycleIntegration.waitUntil("beta request started") { pendingBeta != nil }
        defaults.set(UpdateChannel.stable.rawValue, forKey: UpdateChannel.preferenceKey)
        manager.updateChannelChanged()
        await LifecycleIntegration.waitUntil("stable check finished") { !manager.isCheckingForUpdates }
        check(manager.latestReleaseVersion == "v1.3.7" && !manager.appUpdateAvailable, "stable result replaces beta request")
        pendingBeta!.resume(returning: release("v1.3.9-beta.2", prerelease: true))
        try? await Task.sleep(nanoseconds: 100_000_000)
        check(manager.latestReleaseVersion == "v1.3.7" && !manager.appUpdateAvailable, "late beta cannot overwrite stable")
        check(manager.dmgDownloadURL?.path.contains("v1.3.7") == true, "late beta cannot overwrite asset")
        check(fetched == [.beta, .stable], "channel switch checks immediately")

        defaults.set(false, forKey: VentDaemonManager.updateChecksEnabledKey)
        defaults.set(UpdateChannel.beta.rawValue, forKey: UpdateChannel.preferenceKey)
        manager.updateChannelChanged()
        check(manager.latestReleaseVersion == nil && manager.dmgDownloadURL == nil, "switch clears cached offer")
        check(fetched.count == 2 && !manager.isCheckingForUpdates, "disabled automatic checks stay disabled")
        check(defaults.object(forKey: VentDaemonManager.lastUpdateCheckDateKey) == nil, "old channel throttle cleared")
        check(UpdateChannel.saved() == .beta, "channel persisted")

        let next = VentDaemonManager(startRefreshLoop: false, fetchRelease: { _ in release("v1.3.9-beta.2", prerelease: true) })
        next.bundledVersion = "1.3.9-beta.1"
        next.checkForUpdates(manual: true)
        await LifecycleIntegration.waitUntil("manual beta check finished") { !next.isCheckingForUpdates }
        check(next.appUpdateAvailable, "manual check works with automatic checks disabled")
        next.bundledVersion = "1.3.9-rc.1"
        check(!next.appUpdateAvailable, "older beta never offered as downgrade from RC")
        next.helperVersion = "1.3.9-beta.1"
        check(next.helperNeedsUpdate, "helper prerelease difference detected")
        next.helperVersion = next.bundledVersion
        check(!next.helperNeedsUpdate, "matching helper needs no update")
        next.helperVersion = "1.3.9"
        check(!next.helperNeedsUpdate, "newer stable helper is not offered a downgrade to RC")
        for channel in UpdateChannel.allCases {
            defaults.set(channel.rawValue, forKey: UpdateChannel.preferenceKey)
            let promotion = VentDaemonManager(startRefreshLoop: false, fetchRelease: { selected in
                GitHubRelease.newest(in: [release("v1.3.9-beta.1", prerelease: true), release("v1.3.9")], channel: selected)
            })
            promotion.bundledVersion = "1.3.9-beta.1"
            promotion.checkForUpdates(manual: true)
            await LifecycleIntegration.waitUntil("stable promotion check finished") { !promotion.isCheckingForUpdates }
            check(promotion.appUpdateAvailable && promotion.latestReleaseVersion == "v1.3.9", "stable offered to installed beta in both channels")
            check(UpdateChannel.saved() == channel, "promotion preserves selected channel")
        }
        defaults.set(UpdateChannel.beta.rawValue, forKey: UpdateChannel.preferenceKey)
        defaults.set(true, forKey: VentDaemonManager.updateChecksEnabledKey)
        ReleaseProtocol.respond = { _ in (200, data([beta, fixture("v1.3.10"), stable])) }
        let scheduled = VentDaemonManager(startRefreshLoop: false, fetchRelease: { channel in
            try await ReleaseChecker.fetch(channel: channel, session: session)
        })
        scheduled.bundledVersion = "1.3.9-beta.2"
        scheduled.checkForUpdatesIfDue()
        check(!scheduled.isCheckingForUpdates, "recent check throttled on reopen")
        defaults.set(Date.distantPast, forKey: VentDaemonManager.lastUpdateCheckDateKey)
        scheduled.checkForUpdatesIfDue()
        await LifecycleIntegration.waitUntil("daily release check finished") { !scheduled.isCheckingForUpdates }
        check(scheduled.appUpdateAvailable && scheduled.dmgDownloadURL?.path.contains("/v1.3.10/") == true &&
              UpdateChannel.saved() == .beta, "Beta recommends newer stable DMG without switching channels")

        let downloadBase = ProcessInfo.processInfo.environment["VENT_TEST_DOWNLOAD_URL"]!
        for suffix in ["/artifact.dmg", "/missing.dmg"] {
            let downloader = UpdateDownloader()
            var completions = 0
            var result: Result<URL, Error>?
            downloader.onDownloadComplete = { received in
                completions += 1
                result = received
            }
            downloader.startDownload(from: URL(string: downloadBase + suffix)!)
            await LifecycleIntegration.waitUntil("download completed") { result != nil }
            switch result! {
            case .success(let file):
                check(suffix != "/missing.dmg" && FileManager.default.fileExists(atPath: file.path), "successful download saved")
                check(file.deletingLastPathComponent().lastPathComponent.hasPrefix("vent-download-"), "download uses private directory")
                try? FileManager.default.removeItem(at: file.deletingLastPathComponent())
            case .failure:
                check(suffix == "/missing.dmg", "HTTP error rejected")
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
            check(completions == 1, "download callback fires once")
        }
        print("PASS update service and channel lifecycle")
    }
}
