import AppKit
import Combine
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popupPanel: FloatingPanel!
    private var barPanel: BarPanel!
    private var barHosting: NSHostingView<HorizontalBarView>!
    private var store: TaskStore!
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        store = TaskStore()
        setupStatusItem()
        setupPopupPanel()
        setupBarPanel()
        observeStore()

        if store.barVisible {
            showBar()
        }
    }

    // MARK: - Status item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "pencil.line", accessibilityDescription: "BiTodo")
            button.image?.isTemplate = true
            button.action = #selector(togglePopup)
            button.target = self
        }
    }

    // MARK: - Popup panel (settings + add task)

    private func setupPopupPanel() {
        let initialSize = NSRect(x: 0, y: 0, width: 300, height: 400)
        popupPanel = FloatingPanel(contentRect: initialSize)

        let rootView = ContentView().environmentObject(store)
        let hosting = NSHostingController(rootView: rootView)
        hosting.sizingOptions = [.preferredContentSize]
        popupPanel.contentViewController = hosting
    }

    @objc private func togglePopup() {
        if popupPanel.isVisible {
            popupPanel.orderOut(nil)
        } else {
            positionPopup()
            popupPanel.orderFrontRegardless()
            popupPanel.makeKey()
        }
    }

    private func positionPopup() {
        guard let button = statusItem.button,
              let buttonWindow = button.window else { return }
        let buttonFrame = buttonWindow.frame
        let panelSize = popupPanel.frame.size
        let screen = buttonWindow.screen ?? NSScreen.main
        guard let screenFrame = screen?.visibleFrame else { return }

        var x = buttonFrame.midX - panelSize.width / 2
        x = max(screenFrame.minX + 4, min(x, screenFrame.maxX - panelSize.width - 4))

        let y = buttonFrame.minY - panelSize.height - 4
        popupPanel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    // MARK: - Horizontal bar panel

    private func setupBarPanel() {
        barPanel = BarPanel()

        let view = HorizontalBarView(store: store) { [weak self] in
            self?.store.barVisible = false
        }
        barHosting = NSHostingView(rootView: view)
        barHosting.translatesAutoresizingMaskIntoConstraints = true
        barHosting.autoresizingMask = []
        barPanel.contentView = barHosting
    }

    private func observeStore() {
        store.$barVisible
            .receive(on: DispatchQueue.main)
            .sink { [weak self] visible in
                guard let self = self else { return }
                if visible {
                    self.showBar()
                } else {
                    self.barPanel?.orderOut(nil)
                }
            }
            .store(in: &cancellables)

        store.$tasks
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                if self.barPanel?.isVisible == true {
                    DispatchQueue.main.async { self.updateBarFrame() }
                }
            }
            .store(in: &cancellables)
    }

    private func showBar() {
        updateBarFrame()
        barPanel.orderFrontRegardless()
    }

    private func updateBarFrame() {
        barHosting.layoutSubtreeIfNeeded()
        let fitting = barHosting.fittingSize
        let size = NSSize(
            width: max(fitting.width, 80),
            height: max(fitting.height, 32)
        )

        let screen = NSScreen.main ?? barPanel.screen
        guard let screenFrame = screen?.frame,
              let visibleFrame = screen?.visibleFrame else { return }

        let x = screenFrame.midX - size.width / 2
        let y = visibleFrame.maxY - size.height - 2

        barPanel.setFrame(
            NSRect(x: x, y: y, width: size.width, height: size.height),
            display: true,
            animate: false
        )
        barHosting.frame = NSRect(origin: .zero, size: size)
    }
}
