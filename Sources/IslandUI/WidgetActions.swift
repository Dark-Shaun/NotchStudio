/// Things a widget can do in the notch (in the editor widgets are only pictures).
@MainActor
public struct WidgetActions {
    public var playPause: () -> Void = {}
    public var next: () -> Void = {}
    public var previous: () -> Void = {}

    public init() {}
}
