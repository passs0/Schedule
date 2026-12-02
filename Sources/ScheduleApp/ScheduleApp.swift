import SwiftUI
import AppKit
import ScheduleCore

final class ScheduleAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

@main
struct ScheduleApp: App {
    @NSApplicationDelegateAdaptor(ScheduleAppDelegate.self) private var appDelegate
    @State private var store = WorkspaceStore()

    var body: some Scene {
        Window("Schedule", id: "welcome") {
            WelcomeWindowView(store: store)
                .tint(ScheduleTheme.accent)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)

        WindowGroup("Schedule", id: "workspace") {
            MainWindowView(store: store)
                .tint(ScheduleTheme.accent)
        }
        .defaultSize(width: 1280, height: 800)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") {
                    UpdateChecker.check(repo: "passs0/Schedule", appName: "Schedule")
                }
            }

            CommandGroup(replacing: .newItem) {
                Button("New Project…") {
                    NotificationCenter.default.post(name: .scheduleNewProject, object: nil)
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("Open / Import…") {
                    NotificationCenter.default.post(name: .scheduleOpenDocument, object: nil)
                }
                .keyboardShortcut("o", modifiers: .command)
            }

            CommandGroup(replacing: .saveItem) {
                Button("Save") {
                    NotificationCenter.default.post(name: .scheduleSaveDocument, object: nil)
                }
                .keyboardShortcut("s", modifiers: .command)

                Button("Save As…") {
                    NotificationCenter.default.post(name: .scheduleSaveDocumentAs, object: nil)
                }
                .keyboardShortcut("s", modifiers: [.command, .shift])
            }

            CommandMenu("Task") {
                Button("New Task") {
                    NotificationCenter.default.post(name: .scheduleNewTask, object: nil)
                }
                .keyboardShortcut(.return, modifiers: .command)

                Button("New Milestone") {
                    NotificationCenter.default.post(name: .scheduleNewMilestone, object: nil)
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])

                Divider()

                Button("Indent") {
                    NotificationCenter.default.post(name: .scheduleIndentTask, object: nil)
                }
                .keyboardShortcut("]", modifiers: .command)

                Button("Outdent") {
                    NotificationCenter.default.post(name: .scheduleOutdentTask, object: nil)
                }
                .keyboardShortcut("[", modifiers: .command)

                Divider()

                Button("Start After Previous Task") {
                    NotificationCenter.default.post(name: .scheduleLinkPrevious, object: nil)
                }
                .keyboardShortcut("l", modifiers: .command)

                Button("Add Relationship…") {
                    NotificationCenter.default.post(name: .scheduleAddDependency, object: nil)
                }
                .keyboardShortcut("d", modifiers: .command)

                Divider()

                Button("Toggle Inspector") {
                    NotificationCenter.default.post(name: .scheduleToggleInspector, object: nil)
                }
                .keyboardShortcut("i", modifiers: .command)
            }
        }

        Settings {
            ScheduleSettingsView()
                .tint(ScheduleTheme.accent)
        }
    }
}

private enum AppLanguageOption: String, CaseIterable, Identifiable {
    case system
    case english
    case traditionalChinese

    var id: String { rawValue }

    var label: LocalizedStringKey {
        switch self {
        case .system: return "System Default"
        case .english: return "English"
        case .traditionalChinese: return "繁體中文（台灣）"
        }
    }

    static func currentSelection() -> AppLanguageOption {
        guard let langs = UserDefaults.standard.array(forKey: "AppleLanguages") as? [String],
              let first = langs.first else {
            return .system
        }
        if first.hasPrefix("zh-Hant") {
            return .traditionalChinese
        }
        if first.hasPrefix("en") {
            return .english
        }
        return .system
    }

    func apply() {
        switch self {
        case .system:
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        case .english:
            UserDefaults.standard.set(["en"], forKey: "AppleLanguages")
        case .traditionalChinese:
            UserDefaults.standard.set(["zh-Hant-TW"], forKey: "AppleLanguages")
        }
    }
}

private struct ScheduleSettingsView: View {
    @State private var selectedLanguage: AppLanguageOption = AppLanguageOption.currentSelection()
    @State private var initialLanguage: AppLanguageOption = AppLanguageOption.currentSelection()

    var body: some View {
        Form {
            Picker("Language", selection: $selectedLanguage) {
                ForEach(AppLanguageOption.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            .onChange(of: selectedLanguage) { _, newValue in
                newValue.apply()
            }

            if selectedLanguage != initialLanguage {
                HStack(spacing: 10) {
                    Text("Restart Schedule to apply the new language.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Relaunch Now") {
                        relaunchApp()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            } else {
                Text("Changes take effect after relaunching Schedule.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 150)
    }

    private func relaunchApp() {
        let url = Bundle.main.bundleURL
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: url, configuration: config) { _, _ in
            DispatchQueue.main.async {
                NSApp.terminate(nil)
            }
        }
    }
}
