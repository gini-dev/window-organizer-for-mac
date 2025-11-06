import Cocoa
import ApplicationServices

struct WindowInfo: Codable {
    let appName: String
    let windowTitle: String
    let frame: CGRect
    let windowIndex: Int
}

class WindowManager {
    static let shared = WindowManager()

    private let savedLayoutsKey = "savedWindowLayouts"
    private var savedLayouts: [WindowInfo] = []

    private init() {}

    // Capture current window layout
    func captureWindowLayout() -> [WindowInfo] {
        var windowInfos: [WindowInfo] = []

        guard let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            print("Failed to get window list")
            return []
        }

        // Get all running applications
        let runningApps = NSWorkspace.shared.runningApplications

        for window in windows {
            guard let ownerPID = window[kCGWindowOwnerPID as String] as? pid_t,
                  let bounds = window[kCGWindowBounds as String] as? [String: CGFloat],
                  let x = bounds["X"],
                  let y = bounds["Y"],
                  let width = bounds["Width"],
                  let height = bounds["Height"],
                  width > 0,
                  height > 0 else {
                continue
            }

            // Get app name from PID
            guard let app = runningApps.first(where: { $0.processIdentifier == ownerPID }),
                  let appName = app.localizedName else {
                continue
            }

            // Skip system apps and menu bars
            if appName == "Window Server" || appName == "Dock" {
                continue
            }

            let windowTitle = window[kCGWindowName as String] as? String ?? ""
            let frame = CGRect(x: x, y: y, width: width, height: height)

            let windowInfo = WindowInfo(
                appName: appName,
                windowTitle: windowTitle,
                frame: frame,
                windowIndex: windowInfos.count
            )

            windowInfos.append(windowInfo)
        }

        return windowInfos
    }

    // Save window layout to UserDefaults
    func saveWindowLayout() -> Bool {
        let layout = captureWindowLayout()

        guard !layout.isEmpty else {
            print("No windows to save")
            return false
        }

        savedLayouts = layout

        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(layout)
            UserDefaults.standard.set(data, forKey: savedLayoutsKey)
            UserDefaults.standard.synchronize()

            print("Saved \(layout.count) windows")
            return true
        } catch {
            print("Failed to save window layout: \(error)")
            return false
        }
    }

    // Load saved window layout
    func loadSavedLayout() -> [WindowInfo]? {
        guard let data = UserDefaults.standard.data(forKey: savedLayoutsKey) else {
            return nil
        }

        do {
            let decoder = JSONDecoder()
            let layout = try decoder.decode([WindowInfo].self, from: data)
            return layout
        } catch {
            print("Failed to load window layout: \(error)")
            return nil
        }
    }

    // Restore window layout using Accessibility API
    func restoreWindowLayout() -> Bool {
        guard let savedLayout = loadSavedLayout() else {
            print("No saved layout found")
            return false
        }

        guard savedLayout.count > 0 else {
            print("Saved layout is empty")
            return false
        }

        print("Restoring \(savedLayout.count) windows...")

        var restoredCount = 0
        let runningApps = NSWorkspace.shared.runningApplications

        for windowInfo in savedLayout {
            // Find the application
            guard let app = runningApps.first(where: { $0.localizedName == windowInfo.appName }) else {
                print("App not running: \(windowInfo.appName)")
                continue
            }

            // Get AX application
            let axApp = AXUIElementCreateApplication(app.processIdentifier)

            // Get windows
            var value: CFTypeRef?
            let result = AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &value)

            guard result == .success,
                  let windows = value as? [AXUIElement],
                  windows.count > windowInfo.windowIndex else {
                print("Failed to get windows for \(windowInfo.appName)")
                continue
            }

            // Get the window at the specified index (or first available)
            let windowIndex = min(windowInfo.windowIndex, windows.count - 1)
            let window = windows[windowIndex]

            // Set window position
            var position = CGPoint(x: windowInfo.frame.origin.x, y: windowInfo.frame.origin.y)
            var positionValue = AXValueCreate(.cgPoint, &position)!
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, positionValue)

            // Set window size
            var size = CGSize(width: windowInfo.frame.size.width, height: windowInfo.frame.size.height)
            var sizeValue = AXValueCreate(.cgSize, &size)!
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)

            restoredCount += 1
        }

        print("Restored \(restoredCount) out of \(savedLayout.count) windows")
        return restoredCount > 0
    }
}
