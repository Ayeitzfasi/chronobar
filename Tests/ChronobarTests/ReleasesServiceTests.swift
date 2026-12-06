import Foundation
import Testing
@testable import Chronobar

/// "Check for Updates…": it opens the releases page and nothing else, and shows the bundle's version.
/// No browser is opened: the opener is replaced.
@Suite("Check for Updates")
struct ReleasesServiceTests {
    @Test("the releases page is exactly Chronobar's latest release on GitHub")
    func address() {
        #expect(ReleasesService.releasesURL.absoluteString == "https://github.com/Ayeitzfasi/chronobar/releases/latest")
    }

    @Test("Check for Updates hands that address to the opener, once, and does nothing else")
    func opensOnce() {
        var opened: [URL] = []
        ReleasesService.openReleasesPage { opened.append($0); return true }
        #expect(opened == [ReleasesService.releasesURL])
    }

    @Test("the address is written in one place in the app's code")
    func oneDefinition() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Chronobar")
        let files = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
        var count = 0
        for case let url as URL in files where url.pathExtension == "swift" {
            count += try String(contentsOf: url, encoding: .utf8).components(separatedBy: "chronobar/releases").count - 1
        }
        #expect(count == 1)
    }

    @Test("the version text comes from the bundle's CFBundleShortVersionString")
    func versionFromBundle() {
        #expect(ReleasesService.versionText(info: ["CFBundleShortVersionString": "2.0.0"], isAppBundle: true) == "Version 2.0.0")
        #expect(ReleasesService.versionText(info: ["CFBundleShortVersionString": "2.1.3"], isAppBundle: true) == "Version 2.1.3")
        #expect(ReleasesService.versionText(info: [:], isAppBundle: true) == "Development build")
        #expect(ReleasesService.versionText(info: ["CFBundleShortVersionString": "2.0.0"], isAppBundle: false) == "Development build",
                "outside an app bundle (swift run, the tests) there is no app version")
        #expect(ReleasesService.versionText(bundle: .main) == "Development build", "the test runner is not Chronobar.app")
    }
}
