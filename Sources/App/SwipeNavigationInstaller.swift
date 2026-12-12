import SwiftUI
import UIKit
import ShijiCore

/// 在窗口上安装左右轻扫识别器，用来切换底部标签。
///
/// 为什么不用 SwiftUI 的 `DragGesture`：加在 TabView 上的拖动会被子级滚动视图吞掉，
/// 实际不会触发；而 `UISwipeGestureRecognizer` 是离散手势，不会阻塞列表滚动。
struct SwipeNavigationInstaller: UIViewRepresentable {
    let onSwipe: (SwipeDirection) -> Void

    func makeUIView(context: Context) -> WindowHookView {
        let view = WindowHookView()
        view.isUserInteractionEnabled = false
        view.onWindowChange = { window in
            context.coordinator.attach(to: window)
        }
        return view
    }

    func updateUIView(_ uiView: WindowHookView, context: Context) {
        context.coordinator.onSwipe = onSwipe
        uiView.onWindowChange = { window in
            context.coordinator.attach(to: window)
        }
        context.coordinator.attach(to: uiView.window)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onSwipe: onSwipe)
    }

    /// 只用来拿到 window 的透明视图。
    final class WindowHookView: UIView {
        var onWindowChange: ((UIWindow?) -> Void)?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            onWindowChange?(window)
        }
    }

    final class Coordinator: NSObject {
        var onSwipe: (SwipeDirection) -> Void
        private var installed = false
        private weak var weakWindow: UIWindow?

        init(onSwipe: @escaping (SwipeDirection) -> Void) {
            self.onSwipe = onSwipe
        }

        func attach(to window: UIWindow?) {
            guard !installed, let window else { return }
            weakWindow = window

            let left = makeRecognizer(direction: .left, action: #selector(handleLeft))
            let right = makeRecognizer(direction: .right, action: #selector(handleRight))
            window.addGestureRecognizer(left)
            window.addGestureRecognizer(right)

            installed = true
        }

        private func makeRecognizer(
            direction: UISwipeGestureRecognizer.Direction,
            action: Selector
        ) -> UISwipeGestureRecognizer {
            let recognizer = UISwipeGestureRecognizer(target: self, action: action)
            recognizer.direction = direction
            // 不吞掉触摸，避免影响列表滚动与行内交互
            recognizer.cancelsTouchesInView = false
            recognizer.delaysTouchesBegan = false
            recognizer.delegate = self
            return recognizer
        }

        @objc private func handleLeft() { fire(.left) }
        @objc private func handleRight() { fire(.right) }

        private func fire(_ direction: SwipeDirection) {
            // 有弹层（sheet / 全屏）时不切换，避免影响弹层内的横向操作
            guard let window = weakWindow else { return }
            guard window.rootViewController?.presentedViewController == nil else { return }
            onSwipe(direction)
        }
    }
}

extension SwipeNavigationInstaller.Coordinator: UIGestureRecognizerDelegate {
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        true
    }
}
