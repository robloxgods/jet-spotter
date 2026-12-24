import SwiftUI

/// The "Allow Image Zoom" option. It is off until someone turns it on.
enum ImageZoom {
    static let storageKey = "allowsImageZoom"
}

/// A photo that can be looked at in full screen.
struct ZoomablePhoto {
    let name: String
    /// What VoiceOver says.
    let label: String
    /// What the player can see of it, where 1 is the whole width and height. The rest stays hidden.
    var visiblePart = CGRect(x: 0, y: 0, width: 1, height: 1)
    /// Shows a small credit under the photo. Photos in a puzzle have theirs on the page.
    var source: Aircraft.Source?

    var image: UIImage? {
        guard let photo = UIImage(named: name) else { return nil }
        guard visiblePart.width < 1 || visiblePart.height < 1 else { return photo }
        guard let whole = photo.cgImage else { return nil }
        let width = CGFloat(whole.width), height = CGFloat(whole.height)
        // Rounded inward, so it never shows more than the page does.
        let left = (visiblePart.minX * width).rounded(.up), right = (visiblePart.maxX * width).rounded(.down)
        let top = (visiblePart.minY * height).rounded(.up), bottom = (visiblePart.maxY * height).rounded(.down)
        let part = CGRect(x: left, y: top, width: max(right - left, 1), height: max(bottom - top, 1))
        return whole.cropping(to: part).map { UIImage(cgImage: $0) }
    }
}

extension AppNavigation {
    /// Shows a photo in full screen, over everything else. Nil closes it.
    func showInFullScreen(_ photo: ZoomablePhoto?) {
        // It fades in by itself instead of sliding up.
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { fullScreenPhoto = photo }
    }
}

extension View {
    /// Only for the whole app. A page can be rebuilt when it rotates, which would close the photo.
    func showsFullScreenPhoto(of navigation: AppNavigation) -> some View {
        fullScreenCover(isPresented: Binding(
            get: { navigation.fullScreenPhoto != nil },
            set: { if !$0 { navigation.showInFullScreen(nil) } }
        )) {
            if let photo = navigation.fullScreenPhoto {
                FullScreenPhoto(photo: photo) { navigation.showInFullScreen(nil) }
                    .presentationBackground(.clear)
            }
        }
    }

    /// Makes a photo open in full screen when it is tapped, and puts a magnifying glass in its corner.
    /// Does nothing if "Allow Image Zoom" is off.
    func opensFullScreen(_ photo: ZoomablePhoto) -> some View {
        modifier(OpensFullScreen(photo: photo))
    }
}

private struct OpensFullScreen: ViewModifier {
    let photo: ZoomablePhoto
    @AppStorage(ImageZoom.storageKey) private var allowsZoom = false
    @Environment(AppNavigation.self) private var navigation: AppNavigation?

    func body(content: Content) -> some View {
        if allowsZoom {
            Button {
                Haptics.play(.press)
                navigation?.showInFullScreen(photo)
            } label: {
                content
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "plus.magnifyingglass")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.primary)
                            .frame(width: 38, height: 38)
                            .background(.regularMaterial, in: .circle)
                            .padding(10)
                    }
                    .contentShape(.rect)
            }
            .buttonStyle(PressableCardStyle())
            .accessibilityLabel(photo.label)
            .accessibilityHint("Shows the photo in full screen".translated)
        } else {
            content
        }
    }
}

// MARK: - Full screen

private struct FullScreenPhoto: View {
    let photo: ZoomablePhoto
    let close: () -> Void
    @State private var isVisible = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black
                .ignoresSafeArea()
            if let image = photo.image {
                PhotoScroller(image: image, label: photo.label)
                    .ignoresSafeArea()
            }
            Button {
                Haptics.play(.press)
                close()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: .circle)
                    .environment(\.colorScheme, .dark)
                    .contentShape(.circle)
            }
            .buttonStyle(PressableCardStyle())
            .accessibilityLabel("Close".translated)
            .padding(16)
        }
        .overlay(alignment: .bottom) {
            if let source = photo.source {
                Text("\("Photo by %@".translated(with: source.author)) · \(source.license.translated)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.5), in: .capsule)
                    .padding(16)
                    // Doesn't get in the way of zooming.
                    .allowsHitTesting(false)
            }
        }
        .keepsAppTextSize()
        .opacity(isVisible ? 1 : 0)
        .onAppear { withAnimation(.smooth(duration: 0.2)) { isVisible = true } }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, close)
    }
}

private struct PhotoScroller: UIViewRepresentable {
    let image: UIImage
    let label: String

    func makeUIView(context: Context) -> PhotoScrollView { PhotoScrollView(image: image, label: label) }
    func updateUIView(_ view: PhotoScrollView, context: Context) {}
}

/// Zooms by pinching or double tapping, and moves by dragging.
private final class PhotoScrollView: UIScrollView, UIScrollViewDelegate {
    /// Compared to the whole photo fitting on the screen.
    private static let maxZoom: CGFloat = 12
    private static let doubleTapZoom: CGFloat = 3

    private let photo: UIImageView
    private var laidOutSize = CGSize.zero
    /// The spot of the photo in the middle of the screen.
    private var middle = CGPoint.zero

    init(image: UIImage, label: String) {
        photo = UIImageView(image: image)
        super.init(frame: .zero)
        photo.isAccessibilityElement = true
        photo.accessibilityLabel = label
        addSubview(photo)
        contentSize = photo.bounds.size
        // Keeps the photo in the middle while it is smaller than the screen.
        contentAlignmentPoint = CGPoint(x: 0.5, y: 0.5)
        contentInsetAdjustmentBehavior = .never
        showsVerticalScrollIndicator = false
        showsHorizontalScrollIndicator = false
        decelerationRate = .fast
        delegate = self

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(doubleTapped))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)
    }

    required init?(coder: NSCoder) { fatalError("Not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != laidOutSize else {
            // This also runs whenever it moves or zooms.
            middle = photo.convert(CGPoint(x: bounds.midX, y: bounds.midY), from: self)
            return
        }
        guard bounds.width > 0, bounds.height > 0, let size = photo.image?.size else { return }
        // After rotating, it stays zoomed in on the same spot.
        let isFirst = laidOutSize == .zero
        let zoom = isFirst ? 1 : zoomScale / minimumZoomScale
        let middle = middle
        laidOutSize = bounds.size

        let fit = min(bounds.width / size.width, bounds.height / size.height)
        // The minimum may never be above the maximum, not even in between, or pinching stops working.
        maximumZoomScale = max(fit, minimumZoomScale) * Self.maxZoom
        minimumZoomScale = fit
        maximumZoomScale = fit * Self.maxZoom
        zoomScale = fit * zoom
        guard zoom > 1 else { return }
        contentOffset = CGPoint(
            x: Self.offset(of: middle.x * zoomScale, content: contentSize.width, screen: bounds.width),
            y: Self.offset(of: middle.y * zoomScale, content: contentSize.height, screen: bounds.height)
        )
    }

    /// Where to scroll to get a spot into the middle, without going past the edges.
    private static func offset(of spot: CGFloat, content: CGFloat, screen: CGFloat) -> CGFloat {
        content <= screen ? (content - screen) / 2 : min(max(spot - screen / 2, 0), content - screen)
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { photo }

    /// Zooms in on the spot, or back out if it is already zoomed in.
    @objc private func doubleTapped(_ tap: UITapGestureRecognizer) {
        guard zoomScale < minimumZoomScale * 1.01 else {
            setZoomScale(minimumZoomScale, animated: true)
            return
        }
        let spot = tap.location(in: photo)
        let scale = minimumZoomScale * Self.doubleTapZoom
        let size = CGSize(width: bounds.width / scale, height: bounds.height / scale)
        zoom(to: CGRect(x: spot.x - size.width / 2, y: spot.y - size.height / 2, width: size.width, height: size.height), animated: true)
    }
}
