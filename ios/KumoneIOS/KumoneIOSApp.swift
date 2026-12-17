import SwiftUI
import AppIntents
import KumoneIOSFeature
import KumoneCore

@main
struct KumoneIOSApp: App {
    @UIApplicationDelegateAdaptor(DownloadAppDelegate.self) private var downloadDelegate

    init() {
        // iOS 这边之前漏了这一步：导入的歌词字体只在 macOS 入口注册过，
        // 冷启动后字体没登记回进程，歌词就静默回落成系统字体。
        LyricFont.registerSelection()
    }
    var body: some Scene {
        WindowGroup {
            IOSMainWindow()
        }
    }
}

final class DownloadAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, handleEventsForBackgroundURLSession identifier: String,
                     completionHandler: @escaping () -> Void) {
        OfflineDownloadEvents.handleBackgroundSession(identifier: identifier, completion: completionHandler)
    }
}

// MARK: - CarPlay

import CarPlay
import UIKit

/// CarPlay template scene delegate — instantiated automatically by UIApplicationSceneManifest in Info.plist.
/// It just forwards the connect/disconnect callbacks into `CarPlayConnector` inside KumoneCore;
/// the app target itself stays as a thin bridge and owns no CarPlay logic of its own.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {}

extension CarPlaySceneDelegate {
    func templateApplicationScene(
        _ scene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        CarPlayConnector.shared.didConnect(
            interfaceController: interfaceController,
            window: scene.carWindow
        )
    }

    func templateApplicationScene(
        _ scene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController
    ) {
        CarPlayConnector.shared.didDisconnect()
    }
}

// MARK: - App Intents（快捷指令）

struct AntunesPlayIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "播放"
    static let description = IntentDescription("继续播放 Antunes 当前歌曲。")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await MainActor.run { AntunesPlaybackBridge.play() }
        return .result()
    }
}

struct AntunesPauseIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "暂停"
    static let description = IntentDescription("暂停 Antunes 当前播放。")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await MainActor.run { AntunesPlaybackBridge.pause() }
        return .result()
    }
}

struct AntunesTogglePlayPauseIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "播放/暂停"
    static let description = IntentDescription("在 Antunes 中切换播放与暂停。")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await MainActor.run { AntunesPlaybackBridge.togglePlayPause() }
        return .result()
    }
}

struct AntunesPlaybackShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AntunesPlayIntent(),
            phrases: ["用 \(.applicationName) 播放"],
            shortTitle: "播放",
            systemImageName: "play.fill"
        )
        AppShortcut(
            intent: AntunesPauseIntent(),
            phrases: ["用 \(.applicationName) 暂停"],
            shortTitle: "暂停",
            systemImageName: "pause.fill"
        )
        AppShortcut(
            intent: AntunesTogglePlayPauseIntent(),
            phrases: ["用 \(.applicationName) 播放暂停"],
            shortTitle: "播放/暂停",
            systemImageName: "playpause.fill"
        )
    }
}
