// Finder range select for Icon view, using Accessibility (on-screen order, groups included).
// On Shift-click (run from a BTT trigger that swallows the click), selects every icon between
// the existing selection and the clicked icon in the front Finder window.
// Build: swiftc -O finder-range-select.swift -o finder-range-select
import Cocoa
import ApplicationServices

func attr(_ e: AXUIElement, _ k: String) -> AnyObject? {
    var v: AnyObject?
    return AXUIElementCopyAttributeValue(e, k as CFString, &v) == .success ? v : nil
}
func children(_ e: AXUIElement) -> [AXUIElement] { attr(e, kAXChildrenAttribute) as? [AXUIElement] ?? [] }
func role(_ e: AXUIElement) -> String { attr(e, kAXRoleAttribute) as? String ?? "" }

// Find the icon view collection (AXList, description "icon view") in the window.
func findIconView(_ e: AXUIElement, depth: Int = 0) -> AXUIElement? {
    if role(e) == "AXList", (attr(e, kAXDescriptionAttribute) as? String) == "icon view" { return e }
    if depth > 6 { return nil }
    for c in children(e) { if let f = findIconView(c, depth: depth + 1) { return f } }
    return nil
}

// Icons in display order, walked depth-first. Each icon is an AXGroup cell wrapping an
// AXImage that carries the filename; the cell is what the icon view's selection holds.
struct Icon { let cell: AXUIElement; let image: AXUIElement }
func collectIcons(_ e: AXUIElement, into out: inout [Icon], depth: Int = 0) {
    for c in children(e) {
        if role(c) == "AXGroup",
           let img = children(c).first(where: { role($0) == "AXImage" && attr($0, "AXFilename") != nil }) {
            out.append(Icon(cell: c, image: img))
        } else if depth < 4 { collectIcons(c, into: &out, depth: depth + 1) }
    }
}

// Exit 0 = handled. Exit 1 = not ours (List/Column view, empty space...): the caller
// should give Finder back the normal Shift-click.
guard NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.finder",
      let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first
else { exit(1) }

let app = AXUIElementCreateApplication(finder.processIdentifier)
guard let winRef = attr(app, kAXFocusedWindowAttribute) else { exit(1) }
guard let iconView = findIconView(winRef as! AXUIElement) else { exit(1) }  // not in Icon view

var icons: [Icon] = []
collectIcons(iconView, into: &icons)
func frame(_ e: AXUIElement) -> CGRect? {
    guard let p = attr(e, kAXPositionAttribute), let s = attr(e, kAXSizeAttribute) else { return nil }
    var pt = CGPoint.zero, sz = CGSize.zero
    AXValueGetValue(p as! AXValue, .cgPoint, &pt); AXValueGetValue(s as! AXValue, .cgSize, &sz)
    return CGRect(origin: pt, size: sz)
}

// The icon under the pointer is the one that was Shift-clicked (BTT swallows the click itself).
let mouse = CGEvent(source: nil)?.location ?? .zero
// Finder only reports the picture's bounds, not the name label under it, so the hit area is
// the picture plus room for a two-line label below and some slack at the sides. Nearest wins.
let hits = icons.indices.compactMap { i -> (Int, CGFloat)? in
    guard let f = frame(icons[i].cell) else { return nil }
    let area = CGRect(x: f.minX - 30, y: f.minY - 6, width: f.width + 60, height: f.height + 42)
    return area.contains(mouse) ? (i, abs(mouse.x - f.midX)) : nil
}
guard let clicked = hits.min(by: { $0.1 < $1.1 })?.0 else { exit(1) }

let selected = icons.indices.filter { (attr(icons[$0].image, kAXSelectedAttribute) as? Bool) == true }
let ends = selected + [clicked]
let lo = ends.min()!, hi = ends.max()!

let range = icons[lo...hi].map { $0.cell } as CFArray
AXUIElementSetAttributeValue(iconView, kAXSelectedChildrenAttribute as CFString, range)
