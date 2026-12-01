import SwiftUI
import GudiDomain

#if DAYREC
/// The 55-minute notice over the break screen (L13, A-231): "You have not moved for 55 min", the line that says how long is
/// left before the recording stops by itself, and one button to keep recording. The auto-stop itself is the recorder's and
/// unchanged; this is only the view and its states. Entry view for the shell: `StopWarningOverBreak` while
/// `DayRecorder.idleWarnMin` is set (the minutes left), `AutoStopLabel` on a day that ended by auto-stop.
struct StopWarningOverBreak: View {
    /// How long the skier has stood still (the break card's minutes).
    let notMovedMin: Int
    /// Minutes before the recording stops (`DayRec.Feed.stopWarnMinutes`).
    let leftMin: Int
    let onKeep: () -> Void
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let c = ski.colors
        // At the accessibility sizes the sheet is taller than the space under the break line: stack them instead of overlaying.
        let stacked = dts.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(ZStackLayout(alignment: .bottom))
        layout {
            BreakCard(minutes: notMovedMin).frame(maxHeight: .infinity)
            VStack(spacing: 12) {
                GudiText(S.appRecAutoTitle(min: String(notMovedMin)), 17, 700).foregroundStyle(c.ink).multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                GudiText(S.appDayrecIdle(min: String(leftMin)), 14).foregroundStyle(c.muted).multilineTextAlignment(.center)
                Button(action: onKeep) {
                    GudiText(S.appRecAutoKeep, 16, 700).foregroundStyle(c.snow).frame(maxWidth: .infinity, minHeight: 52)
                        .background(c.ink, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(18).frame(maxWidth: 520)
            .background(c.paper.opacity(0.96), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(c.rule, lineWidth: 1))
            .padding(.horizontal, 16).padding(.bottom, 16)
            .accessibilityElement(children: .contain)
        }
    }
}

/// "Recording stopped": the label on a day that ended by auto-stop (L13).
struct AutoStopLabel: View {
    @Environment(\.ski) private var ski
    var body: some View {
        GudiText(S.appRecAutoStop, 12, 700).foregroundStyle(ski.colors.ink).padding(.horizontal, 8).padding(.vertical, 3)
            .background(ski.colors.rule, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
#endif
