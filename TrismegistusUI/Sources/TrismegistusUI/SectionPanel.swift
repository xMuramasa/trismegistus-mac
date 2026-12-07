import SwiftUI

/// The paired device as the panel's bottom row shows it.
public struct DeviceStatus: Equatable, Sendable {
    public let name: String
    public let state: LinkState
    /// The relay's host, or why there is no link.
    public let detail: String

    public init(name: String, state: LinkState, detail: String) {
        self.name = name
        self.state = state
        self.detail = detail
    }

    /// `linked · hermes.lab.x-muramasa.dev`, `connecting · …`, `offline · token refused`.
    public var line: String {
        let word = switch state {
        case .linked: "linked"
        case .reconnecting: "connecting"
        case .offline: "offline"
        }
        return detail.isEmpty ? word : "\(word) · \(detail)"
    }
}

/// The floating section panel (#69, design 13 #a3; #95 design 95b): translucent dark-panel grey stepping from 93 % to
/// 86 %, a white hairline, `m` corners and the top-right one cut. At the top the window's buttons (AppKit draws them
/// there) and the sidebar toggle, then `// TRISMEGISTUS ——— v0.9`; then one 36 pt row per section (Review, GitHub,
/// Agents) with its count and its shortcut at the right. The current row is lit, with a 3 pt yellow bar at its left
/// edge. The device row at the bottom.
public struct SectionPanel<DeviceMenu: View>: View {
    @Binding var section: WindowSection
    /// A section's count (Review's waiting items, GitHub's Needs check, Agents' running); none: no number.
    let counts: [WindowSection: Int]
    let device: DeviceStatus
    /// `v0.9`, at the end of the label line.
    let version: String
    let onToggle: () -> Void
    let deviceMenu: DeviceMenu

    public init(
        section: Binding<WindowSection>, counts: [WindowSection: Int], device: DeviceStatus, version: String,
        onToggle: @escaping () -> Void, @ViewBuilder deviceMenu: () -> DeviceMenu
    ) {
        self._section = section
        self.counts = counts
        self.device = device
        self.version = version
        self.onToggle = onToggle
        self.deviceMenu = deviceMenu()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer(minLength: 0)
                IconButton("Hide sidebar (⌃⌘S)", symbol: Symbol.sidebar, onInk: true, action: onToggle)
            }
            .frame(height: Size.rowCompact)
            .padding(.bottom, Space.s)
            LabelLine(title: "Trismegistus", trailing: version, onPanel: true)
                .padding(.leading, Space.m).padding(.trailing, Space.m)
                .frame(height: Size.sectionPanel.label)
                .padding(.bottom, Space.s)
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    ForEach(WindowSection.allCases) { row($0) }
                }
            }
            .scrollIndicators(.never)
            DeviceRow(device: device) { deviceMenu }
        }
        .padding(Space.s)
        .background {
            ZStack {
                ChamferedPanel().fill(LinearGradient(colors: [Ink.surface.panel, Ink.surface.panelLow], startPoint: .top, endPoint: .bottom))
                ChamferedPanel(inset: Stroke.hairlineFine).stroke(Ink.line.panelEdge, lineWidth: Stroke.hairline)
                ChamferedPanel.cut(inset: Stroke.hairlineFine).stroke(Ink.line.panelChamfer, lineWidth: Stroke.hairline)
            }
        }
        .environment(\.onSidebar, false)
    }

    private func row(_ entry: WindowSection) -> some View {
        let current = entry == section
        return Button { section = entry } label: {
            PanelRow(symbol: entry.symbol, title: entry.title, isLit: current, isStrong: current) {
                if let n = counts[entry] { Self.count(n, lit: current) }
                // `.rc-key`: 11 pt regular, muted; contour on the current row.
                Text(verbatim: entry.shortcut).typeRole(.caption).monospacedDigit()
                    .foregroundStyle(current ? Ink.line.contour : Ink.text.muted)
            }
        }
        .buttonStyle(.plain)
        .help(entry.help)
        .accessibilityLabel(entry.title + (counts[entry].map { ", \($0)" } ?? ""))
        .accessibilityAddTraits(current ? .isSelected : [])
    }

    private static func count(_ n: Int, lit: Bool) -> some View {
        Text(verbatim: "\(n)").typeRole(.callout).monospacedDigit().foregroundStyle(lit ? Ink.text.onPanel : Ink.text.onPanelQuiet)
    }
}

/// The panel's outline: `m` corners but for the top-right one, cut at 45° (`Size.sectionPanel.chamfer`).
struct ChamferedPanel: Shape {
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        let cut = Size.sectionPanel.chamfer - inset
        var path = Path()
        path.move(to: CGPoint(x: r.minX + Radius.m, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX - cut, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.minY + cut))
        path.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY), radius: Radius.m)
        path.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.minY), radius: Radius.m)
        path.addArc(tangent1End: CGPoint(x: r.minX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.minY), radius: Radius.m)
        path.closeSubpath()
        return path
    }

    /// The cut edge alone, drawn a little brighter than the rest of the hairline.
    static func cut(inset: CGFloat) -> some Shape {
        CutEdge(inset: inset)
    }

    private struct CutEdge: Shape {
        let inset: CGFloat

        func path(in rect: CGRect) -> Path {
            let r = rect.insetBy(dx: inset, dy: inset)
            let cut = Size.sectionPanel.chamfer - inset
            return Path { p in
                p.move(to: CGPoint(x: r.maxX - cut, y: r.minY))
                p.addLine(to: CGPoint(x: r.maxX, y: r.minY + cut))
            }
        }
    }
}

/// A 36 pt panel row: icon, label (Inter 13, on-steel; white and semibold when `isStrong`), then what it says at the
/// right. `isLit` marks it current: a lighter row with a 3 pt yellow bar at its left edge. The pointer lights it faintly.
private struct PanelRow<Trailing: View>: View {
    let symbol: String
    let title: String
    let isLit: Bool
    let isStrong: Bool
    @ViewBuilder let trailing: () -> Trailing
    @State private var hovered = false

    var body: some View {
        HStack(spacing: Space.m) {
            Image(systemName: symbol).font(.system(size: Icon.panel)).frame(width: Icon.panel)
            Text(title).typeRole(.quietTitle, weight: isStrong ? .semibold : nil).lineLimit(1)
            Spacer(minLength: Space.s)
            trailing()
        }
        .foregroundStyle(isStrong ? Ink.text.onPanel : Ink.text.onDark)
        .padding(.leading, Space.m).padding(.trailing, Space.m)
        .frame(height: Size.sectionPanel.row)
        .background {
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .fill(isLit ? Ink.surface.panelRow : hovered ? Ink.surface.panelHover : .clear)
        }
        .overlay(alignment: .leading) {
            if isLit { Rectangle().fill(Ink.selection).frame(width: Stroke.mark).padding(.vertical, Space.s) }
        }
        .contentShape(RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        .onHover { hovered = $0 }
    }
}

/// The panel's bottom row: the device's 28 pt avatar, its name, a status dot with `linked · <host>`, and `…` (`menu`:
/// Settings, Unpair) with a faint edge.
public struct DeviceRow<Menu: View>: View {
    let device: DeviceStatus
    let menu: Menu

    public init(device: DeviceStatus, @ViewBuilder menu: () -> Menu) {
        self.device = device
        self.menu = menu()
    }

    public var body: some View {
        HStack(spacing: Space.m) {
            Image(systemName: Symbol.device).font(.system(size: Icon.panel)).foregroundStyle(Ink.text.onDark)
                .frame(width: Size.avatar.device, height: Size.avatar.device)
                .rounded(Radius.control, fill: Ink.surface.deviceAvatar)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(device.name).typeRole(.headline).foregroundStyle(Ink.text.onPanel).lineLimit(1)
                HStack(spacing: Space.s) {
                    dot
                    Text(device.line).typeRole(.caption).monospacedDigit().foregroundStyle(Ink.text.onPanelQuiet)
                        .lineLimit(1).truncationMode(.tail)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            SwiftUI.Menu { menu } label: { IconCell(symbol: Symbol.ellipsis, onInk: true).edge(Ink.line.panelGuide, radius: Radius.control) }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
                .help("Device")
                .accessibilityLabel("Device actions")
        }
        .padding(.leading, Space.s).padding(.trailing, Space.xs).padding(.top, Space.s).padding(.bottom, Space.xs)
        .frame(minHeight: Size.sectionPanel.device)
        .overlay(alignment: .top) { Rectangle().fill(Ink.line.onDark).frame(height: Stroke.hairline) }
    }

    /// Green linked, yellow while connecting, hollow offline: the word says it too.
    private var dot: some View {
        Circle()
            .fill(device.state == .linked ? Ink.status.online : device.state == .reconnecting ? Ink.selection : .clear)
            .overlay { if device.state == .offline { Circle().strokeBorder(Ink.text.onDark, lineWidth: Stroke.hairline) } }
            .frame(width: Size.marker, height: Size.marker)
            .accessibilityHidden(true)
    }
}

/// A 30 pt icon button's face (`.ib`, `control` corners, #69): in the list column white at 70 % with a rule hairline,
/// in a detail header bare with the hairline; on the dark panel bare with an on-steel glyph. `isOn` (a pane that is
/// open) is sunken with a secondary edge. The pointer turns it white with a contour edge. Also a `Menu`'s label.
public struct IconCell: View {
    let symbol: String
    let isOn: Bool
    let onInk: Bool
    @Environment(\.onSidebar) private var onSidebar
    @State private var hovered = false

    public init(symbol: String, isOn: Bool = false, onInk: Bool = false) {
        self.symbol = symbol
        self.isOn = isOn
        self.onInk = onInk
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        let fill = onInk ? (hovered ? Ink.surface.panelHover : .clear)
            : isOn ? Ink.surface.sunken : hovered ? Ink.surface.raised : onSidebar ? Ink.surface.control : .clear
        let edge = onInk ? Color.clear : isOn ? Ink.text.secondary : hovered ? Ink.line.contour : Ink.line.rule
        Image(systemName: symbol).font(.system(size: Icon.section))
            .foregroundStyle(onInk ? Ink.text.onDark : Ink.text.primary)
            .frame(width: Size.control, height: Size.control)
            .background(fill, in: shape)
            .overlay(shape.strokeBorder(edge, lineWidth: Stroke.hairline))
            .contentShape(shape)
            .onHover { hovered = $0 }
    }
}

/// `IconCell` as a button, the word as tooltip and accessibility label.
public struct IconButton: View {
    let title: String
    let symbol: String
    let isOn: Bool
    let onInk: Bool
    let action: () -> Void

    public init(_ title: String, symbol: String, isOn: Bool = false, onInk: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.symbol = symbol
        self.isOn = isOn
        self.onInk = onInk
        self.action = action
    }

    public var body: some View {
        Button(action: action) { IconCell(symbol: symbol, isOn: isOn, onInk: onInk) }
            .buttonStyle(.plain)
            .help(title)
            .accessibilityLabel(title)
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
