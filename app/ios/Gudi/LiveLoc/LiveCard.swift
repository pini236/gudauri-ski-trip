import SwiftUI
import GudiDomain

/// The card (GL4, M-15): its own sheet right after joining or creating a group, never inside the join form and never on by default.
/// `הקבוצה על ההר`, the group's name, a preview of what the others see (my circle and first name), three signs, one line with the
/// end date and where to pause, the share button (`app.loc_join`) and `app.loc_not_now`. "Not now" keeps the person in the group and calls nothing. At a large
/// text size (GL16) the three signs become a column, the preview drops and the sheet scrolls.
struct LiveCard: View {
    let groupId: String
    let onDone: () -> Void
    @Environment(\.gudi) private var g
    @Environment(\.dynamicTypeSize) private var dts
    @State private var busy = false
    @State private var error: String?
    private var live: LiveLoc { LiveLoc.shared }

    private var group: TripGroup? { live.groups.first { $0.id == groupId } ?? GroupService.shared.api.watch(groupId).now.group }

    var body: some View {
        let big = dts.isAccessibilitySize || dts >= .xxxLarge
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(S.appLocCardTitle, 24, 700).foregroundStyle(g.ink).accessibilityAddTraits(.isHeader)
                    if let n = group?.name { GudiText(n, 15, 500).foregroundStyle(g.ink2) }
                }
                if !big { preview }
                trio(column: big)
                if let line = untilLine { GudiText(line, 13.5, 400).foregroundStyle(g.ink2) }
                if let error { GudiText(error, 13.5, 700).foregroundStyle(g.red) }
                Button(action: join) {
                    GudiText(S.appLocJoin, 16, 700).foregroundStyle(g.onAcc).frame(maxWidth: .infinity, minHeight: 52)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(g.acc))
                }
                .buttonStyle(.plain).disabled(busy)
                Button { live.notNow(groupId); onDone() } label: {
                    GudiText(S.appLocNotNow, 15, 700).foregroundStyle(g.ink).frame(maxWidth: .infinity, minHeight: 48)
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(g.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20).padding(.top, 28).padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    /// What the others see: my circle and first name on a piece of the mountain's snow (no second 3D pass).
    private var preview: some View {
        let me = group?.me
        let first = me?.name.split(separator: " ").first.map(String.init) ?? ""
        return ZStack {
            LinearGradient(colors: [Color(red: 0.86, green: 0.91, blue: 0.96), Color(red: 0.97, green: 0.98, blue: 1)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 6) {
                PersonCircle(userId: me?.userId ?? "me", name: me?.name ?? "", size: 34)
                    .overlay(Circle().stroke(.white, lineWidth: 2)).shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                GudiText(first, 13, 700).foregroundStyle(Color(red: 0.07, green: 0.11, blue: 0.17)).shadow(color: .white, radius: 2)
            }
        }
        .frame(height: 120).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityHidden(true)
    }

    @ViewBuilder private func trio(column: Bool) -> some View {
        let items: [(String, String)] = [("person.2.fill", S.appLocCardWho), ("mappin.circle.fill", S.appLocCardWhat), ("iphone", S.appLocCardWhen)]
        let layout = column ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        layout {
            ForEach(Array(items.enumerated()), id: \.offset) { _, it in
                let (icon, text) = it
                VStack(alignment: column ? .leading : .center, spacing: 6) {
                    Image(systemName: icon).font(.system(size: 18, weight: .semibold)).foregroundStyle(g.acc).accessibilityHidden(true)
                    GudiText(text, 13, 600).foregroundStyle(g.ink).multilineTextAlignment(column ? .leading : .center)
                }
                .frame(maxWidth: .infinity, alignment: column ? .leading : .center)
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(g.surf))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(g.line, lineWidth: 1))
            }
        }
    }

    private var untilLine: String? {
        guard let until = LiveShare.consentPreview(now: Date(), endsOn: group?.endsOn) else { return nil }
        let day = Day(epochDay: Int((until.timeIntervalSince1970 / 86_400).rounded(.down)))
        return S.appLocCardUntil(date: shortDateText(day, Strings.shared.lang))
    }

    private func join() {
        guard !busy else { return }
        busy = true; error = nil
        Task {
            do { try await live.consent(groupId); Fx.shared.success(); onDone() }
            catch { self.error = errorText((error as? ApiError)?.code ?? (error as? ServerError)?.code ?? "offline") }
            busy = false
        }
    }
}
