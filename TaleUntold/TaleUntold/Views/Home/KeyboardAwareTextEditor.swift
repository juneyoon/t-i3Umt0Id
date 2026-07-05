import SwiftUI
import UIKit
import os

/// A UITextView-backed text editor that mirrors iOS Notes app cursor-scroll behaviour.
///
/// When the keyboard appears, `contentInset.bottom` is set to the exact keyboard height
/// (including the suggestion bar). `scrollRangeToVisible` then scrolls the view just
/// enough to keep the cursor one line above the keyboard — no more, no less.
struct KeyboardAwareTextEditor: UIViewRepresentable {
    private static let logger = Logger(subsystem: "com.taleuntold.app", category: "KeyboardAwareTextEditor")

    @Binding var text: String
    var foregroundColor: UIColor
    var font: UIFont
    var onTextChange: (() -> Void)?
    /// Called with `true` when the text view becomes first responder, `false` when it resigns.
    var onFocusChange: ((Bool) -> Void)?
    var inlineImages: [ComposerAttachment] = []

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.delegate = context.coordinator
        textView.font = font
        textView.textColor = foregroundColor
        textView.backgroundColor = .clear
        textView.isScrollEnabled = true
        textView.isEditable = true
        textView.isUserInteractionEnabled = true
        // Mirrors Notes app: swipe down on content dismisses keyboard interactively.
        textView.keyboardDismissMode = .interactive
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 8, bottom: 12, right: 8)

        context.coordinator.textView = textView
        context.coordinator.defaultFont = font
        context.coordinator.defaultColor = foregroundColor

        let nc = NotificationCenter.default
        nc.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.keyboardWillChangeFrame(_:)),
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil
        )
        nc.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.keyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )

        return textView
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        // Keep coordinator styling in sync so inserted attachments use the right font/colour.
        context.coordinator.defaultFont = font
        context.coordinator.defaultColor = foregroundColor
        context.coordinator.inlineImagesByFilename = Dictionary(
            uniqueKeysWithValues: inlineImages.map { ($0.filename, $0.image) }
        )

        let currentSerialized = context.coordinator.serializedText(from: uiView.attributedText)
        if currentSerialized != text {
            let selectedRange = uiView.selectedRange
            uiView.attributedText = context.coordinator.renderedText(from: text, textView: uiView)
            uiView.textColor = foregroundColor
            uiView.font = font
            uiView.selectedRange = selectedRange
        }
        uiView.textColor = foregroundColor
        uiView.font = font
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text, onTextChange: onTextChange, onFocusChange: onFocusChange)
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, UITextViewDelegate {
        var text: Binding<String>
        var onTextChange: (() -> Void)?
        var onFocusChange: ((Bool) -> Void)?
        weak var textView: UITextView?
        var defaultFont: UIFont = .preferredFont(forTextStyle: .body)
        var defaultColor: UIColor = .label
        var inlineImagesByFilename: [String: UIImage] = [:]
        var resizedImagesCache: [String: UIImage] = [:]

        init(text: Binding<String>, onTextChange: (() -> Void)?, onFocusChange: ((Bool) -> Void)?) {
            self.text = text
            self.onTextChange = onTextChange
            self.onFocusChange = onFocusChange
        }

        func textViewDidChange(_ textView: UITextView) {
            text.wrappedValue = serializedText(from: textView.attributedText)
            onTextChange?()
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            onFocusChange?(true)
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            onFocusChange?(false)
        }

        // Scrolls cursor into view after the keyboard finishes animating in.
        // Layout avoidance is handled by SwiftUI (.safeAreaInset), so no contentInset
        // adjustment is needed here.
        @objc func keyboardWillChangeFrame(_ notification: Notification) {
            guard
                let textView,
                let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double,
                let curveRaw = notification.userInfo?[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt
            else { return }

            let options = UIView.AnimationOptions(rawValue: curveRaw << 16)
            UIView.animate(withDuration: duration, delay: 0, options: options) {} completion: { _ in
                textView.scrollRangeToVisible(textView.selectedRange)
            }
        }

        @objc func keyboardWillHide(_ notification: Notification) {
            // No contentInset to reset; SwiftUI handles layout.
        }

        deinit {
            NotificationCenter.default.removeObserver(self)
        }

        func serializedText(from attributedText: NSAttributedString) -> String {
            let fullRange = NSRange(location: 0, length: attributedText.length)
            let mutable = NSMutableString()

            attributedText.enumerateAttributes(in: fullRange) { attributes, range, _ in
                if let token = attributes[InlineImageContent.tokenAttribute] as? String,
                   attributes[.attachment] is NSTextAttachment {
                    mutable.append(token)
                } else {
                    mutable.append(attributedText.attributedSubstring(from: range).string)
                }
            }

            return mutable as String
        }

        func renderedText(from tokenizedText: String, textView: UITextView) -> NSAttributedString {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: defaultFont,
                .foregroundColor: defaultColor
            ]
            let rendered = NSMutableAttributedString()

            for block in InlineImageContent.blocks(from: tokenizedText) {
                switch block {
                case .text(let value):
                    rendered.append(NSAttributedString(string: value, attributes: attrs))
                case .image(let filename):
                    KeyboardAwareTextEditor.logger.debug("Rendering inline image for filename: \(filename, privacy: .public)")
                    guard let image = image(for: filename, in: textView) else {
                        KeyboardAwareTextEditor.logger.error("Inline image missing for filename: \(filename, privacy: .public)")
                        rendered.append(NSAttributedString(string: InlineImageContent.token(for: filename), attributes: attrs))
                        continue
                    }
                    rendered.append(imageAttachmentString(for: image, token: InlineImageContent.token(for: filename), in: textView))
                }
            }

            return rendered
        }

        private func image(for filename: String, in textView: UITextView) -> UIImage? {
            if let image = inlineImagesByFilename[filename] {
                return image
            }
            guard let url = MediaLinkRepository.mediaFileURL(for: filename) else {
                return nil
            }
            return ImageProcessingService.prepareDisplayImage(fromFileAt: url, maxPixelSize: 640)
        }

        private func imageAttachmentString(for image: UIImage, token: String, in textView: UITextView) -> NSAttributedString {
            let viewWidth = textView.bounds.width > 0
                ? textView.bounds.width
                : UIScreen.main.bounds.width - 32
            let insets = textView.textContainerInset
            let fragmentPadding = textView.textContainer.lineFragmentPadding
            let maxWidth = viewWidth - insets.left - insets.right - fragmentPadding * 2
            let maxHeight: CGFloat = 300

            let widthScale = maxWidth / max(image.size.width, 1)
            let heightScale = maxHeight / max(image.size.height, 1)
            let scale = min(widthScale, heightScale, 1.0)
            let targetSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)

            let cacheKey = "\(token)_\(targetSize.width)x\(targetSize.height)"
            let displayImage: UIImage
            if let cached = resizedImagesCache[cacheKey] {
                displayImage = cached
            } else {
                let renderer = UIGraphicsImageRenderer(size: targetSize)
                displayImage = renderer.image { _ in
                    image.draw(in: CGRect(origin: .zero, size: targetSize))
                }
                resizedImagesCache[cacheKey] = displayImage
            }

            let attachment = NSTextAttachment()
            attachment.image = displayImage
            attachment.bounds = CGRect(origin: .zero, size: targetSize)
            return NSAttributedString(attachment: attachment, attributes: [InlineImageContent.tokenAttribute: token])
        }
    }
}
