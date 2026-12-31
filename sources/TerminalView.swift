import SwiftUI
import UIKit

final class TerminalTextView: UITextView {
    private var followsOutput = true
    private var renderedOutput: String?
    private var renderedFontSize: CGFloat = 0

    private var bottomOffset: CGFloat {
        max(-adjustedContentInset.top, contentSize.height - bounds.height + adjustedContentInset.bottom)
    }

    func updateFollowPosition() {
        followsOutput = bottomOffset - contentOffset.y <= 24
    }

    func pauseFollowing() { followsOutput = false }

    func render(_ output: String, fontSize: CGFloat) {
        guard output != renderedOutput || fontSize != renderedFontSize else { return }
        let oldOffset = contentOffset
        let selection = selectedRange
        if output.isEmpty || renderedOutput?.isEmpty != false { followsOutput = true }
        renderedOutput = output
        renderedFontSize = fontSize
        attributedText = ANSIConsoleRenderer.render(output, fontSize: fontSize)
        if selection.location <= textStorage.length, NSMaxRange(selection) <= textStorage.length {
            selectedRange = selection
        }
        layoutManager.ensureLayout(for: textContainer)
        layoutIfNeeded()
        if followsOutput && !isTracking && !isDragging && !isDecelerating {
            scrollToBottom()
        } else {
            let offset = min(max(oldOffset.y, -adjustedContentInset.top), bottomOffset)
            setContentOffset(CGPoint(x: oldOffset.x, y: offset), animated: false)
        }
    }

    func resumeFollowing() {
        followsOutput = true
        scrollToBottom()
    }

    private func scrollToBottom() {
        setContentOffset(CGPoint(x: 0, y: bottomOffset), animated: false)
    }
}

struct TerminalView: UIViewRepresentable {
    let output: String
    var fontSize: CGFloat = 14
    var followRequest = 0
    var accessibilityID = "consoleOutput"

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> TerminalTextView {
        let view = TerminalTextView(frame: .zero, textContainer: nil)
        view.backgroundColor = .clear
        view.isEditable = false
        view.isSelectable = true
        view.isFindInteractionEnabled = true
        view.alwaysBounceVertical = true
        view.textContainer.lineFragmentPadding = 0
        view.textContainerInset = UIEdgeInsets(top: 14, left: 14, bottom: 14, right: 14)
        view.accessibilityIdentifier = accessibilityID
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ view: TerminalTextView, context: Context) {
        view.render(output, fontSize: fontSize)
        if context.coordinator.lastFollowRequest != followRequest {
            context.coordinator.lastFollowRequest = followRequest
            view.resumeFollowing()
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: TerminalTextView, context: Context) -> CGSize? {
        guard let width = proposal.width, let height = proposal.height else { return nil }
        return CGSize(width: width, height: height)
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var lastFollowRequest = 0

        func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            (scrollView as? TerminalTextView)?.pauseFollowing()
        }

        func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
            if !decelerate { (scrollView as? TerminalTextView)?.updateFollowPosition() }
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            (scrollView as? TerminalTextView)?.updateFollowPosition()
        }
    }
}
