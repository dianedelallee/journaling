import SwiftUI

/// Midori-style frame: a thin border with a three-box header row.
struct PageFrame<Left: View, Middle: View, Right: View, Content: View>: View {
    @ViewBuilder var left: Left
    @ViewBuilder var middle: Middle
    @ViewBuilder var right: Right
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            BoxRow(left: { left }, middle: { middle }, right: { right })
            Rectangle().fill(rule).frame(height: hairline)
            content
        }
        .overlay(Rectangle().stroke(rule, lineWidth: hairline))
    }
}

/// Three boxes separated by hairlines, in the Midori header proportions.
struct BoxRow<Left: View, Middle: View, Right: View>: View {
    @ViewBuilder var left: Left
    @ViewBuilder var middle: Middle
    @ViewBuilder var right: Right
    var rightAlignment: Alignment = .trailing

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                left.padding(.horizontal, 10).frame(width: geo.size.width * 0.37, alignment: .leading)
                Rectangle().fill(rule).frame(width: hairline)
                middle.padding(.horizontal, 10).frame(width: geo.size.width * 0.35, alignment: .leading)
                Rectangle().fill(rule).frame(width: hairline)
                right.padding(.horizontal, 10).frame(maxWidth: .infinity, alignment: rightAlignment)
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: 30)
    }
}
