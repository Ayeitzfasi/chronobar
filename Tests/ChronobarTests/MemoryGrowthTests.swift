import AppKit
import SwiftUI
import Testing
@testable import Chronobar

private let memoryProbeEnabled = ProcessInfo.processInfo.environment["MEMORY_PROBE"] == "1"

/// The process's physical footprint in MB: the number `footprint -p` reports.
private func physicalFootprintMB() -> Double {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
    let result = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
            task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
        }
    }
    return result == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : -1
}

/// Redraws the panel many times, as the 1.0 timer did every 30 seconds, and checks that memory does
/// not climb. With a new id for every row on every redraw, as 1.0 had, it grew by 14 to 17 MB over the
/// 1,500 redraws below and kept growing. It takes about 20 seconds and runs only when MEMORY_PROBE=1
/// (it also puts the settings window on screen for a moment):
///
///   MEMORY_PROBE=1 scripts/test.sh --filter MemoryGrowthTests
@Suite("Memory does not grow with redraws", .serialized)
@MainActor
struct MemoryGrowthTests {
    @Test("closing the settings window frees it and its views", .enabled(if: memoryProbeEnabled))
    func settingsWindowIsFreedOnClose() {
        _ = NSApplication.shared
        NSApplication.shared.setActivationPolicy(.accessory)
        let state = AppState(persistence: PersistenceService(store: TestSupport.InMemoryStore()))

        final class Weak { weak var window: NSWindow?; weak var content: NSView? }
        let weakRefs = Weak()
        // In an autorelease pool, so nothing here is kept alive by the pool after the window closes.
        autoreleasepool {
            state.openSettings()
            let window = NSApp.windows.first { $0.title == "Chronobar Settings" }
            #expect(window != nil, "the settings window opened")
            weakRefs.window = window
            weakRefs.content = window?.contentView
            window?.close()
        }
        TestSupport.runMainLoop(for: 0.5)
        #expect(weakRefs.window == nil, "the window is released once it is closed")
        #expect(weakRefs.content == nil, "so is its SwiftUI content")

        // Opening it again makes a fresh one.
        state.openSettings()
        #expect(NSApp.windows.contains { $0.title == "Chronobar Settings" && $0.isVisible })
        NSApp.windows.first { $0.title == "Chronobar Settings" }?.close()
        TestSupport.runMainLoop(for: 0.2)
    }

    @Test("the Chronobar window opens once however often it is asked for, and closing it frees it and its views", .enabled(if: memoryProbeEnabled))
    func mainWindowIsOneAndFreedOnClose() {
        _ = NSApplication.shared
        NSApplication.shared.setActivationPolicy(.accessory)
        let state = AppState(persistence: PersistenceService(store: TestSupport.InMemoryStore()))
        func chronobarWindows() -> [NSWindow] { NSApp.windows.filter { $0.title == "Chronobar" } }

        final class Weak { weak var window: NSWindow?; weak var content: NSView? }
        let weakRefs = Weak()
        autoreleasepool {
            state.openMainWindow()
            state.openMainWindow()
            state.openMainWindow()
            #expect(chronobarWindows().count == 1, "three asks, one window")
            let window = chronobarWindows().first
            #expect(window?.isVisible == true)
            weakRefs.window = window
            weakRefs.content = window?.contentView

            // Hidden, as a minimised window is not visible either: asking again brings it back, with no second.
            window?.orderOut(nil)
            state.openMainWindow()
            #expect(chronobarWindows().count == 1)
            #expect(chronobarWindows().first === window)
            #expect(window?.isVisible == true)

            window?.close()
        }
        TestSupport.runMainLoop(for: 0.5)
        #expect(chronobarWindows().isEmpty, "closing the window leaves no Chronobar window, and the app is still running")
        #expect(weakRefs.window == nil, "the window is released once it is closed")
        #expect(weakRefs.content == nil, "so is its SwiftUI content")

        state.openMainWindow()
        #expect(chronobarWindows().count == 1 && chronobarWindows().first?.isVisible == true, "opening again makes a fresh one")
        chronobarWindows().first?.close()
        TestSupport.runMainLoop(for: 0.2)
    }

    @Test("1,250 redraws of the panel, after 250 to settle, add under 8 MB", .enabled(if: memoryProbeEnabled))
    func redrawsDoNotGrow() {
        _ = NSApplication.shared
        NSApplication.shared.setActivationPolicy(.accessory)
        let state = AppState(persistence: PersistenceService(store: TestSupport.InMemoryStore()))
        let host = NSHostingView(rootView: MenuBarContentView().environmentObject(state))
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: host.fittingSize),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        window.orderFrontRegardless()

        func redraw(_ times: Int) {
            for _ in 0..<times {
                state.objectWillChange.send()
                TestSupport.runMainLoop(for: 0.01)
            }
        }

        TestSupport.runMainLoop(for: 1)
        redraw(250)   // let caches and one-off allocations settle first
        let settled = physicalFootprintMB()
        redraw(1_250)
        let grown = physicalFootprintMB() - settled
        window.orderOut(nil)
        print("MEMORY_PROBE settled \(settled) MB, then \(grown) MB more after 1250 redraws")
        #expect(grown < 8, "memory grew by \(grown) MB over 1,250 redraws")
    }
}
