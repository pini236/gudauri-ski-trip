import SwiftUI

#if DEBUG
/// The component sheet for screenshots (qaRoute `kit`, `app/ios/qa/shots/i1b.txt`): the kit in the language and mode
/// the run sets, at the size the flag `text=` sets. DEBUG only; labels are plain on purpose.
struct KitSheet: View {
    @Environment(\.ski) private var ski
    var body: some View {
        let night = ski.colors.dark
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GudiText("Tatra 2 · מסלול", 22, 700)
                GudiText("Тетра 2 · ტატრა · Gudauri", 17, 400)
                GudiText("ქართული ტექსტი 13.5", 13.5, 500)
                HStack(alignment: .firstTextBaseline, spacing: 6) { GudiNumber("48", 48); GudiText("km/h", 15, 500) }
                GudiNumber("11,090", 120)
                Button { } label: { GudiText("Primary", 16, 600) }.buttonStyle(GudiButtonStyle(kind: .primary))
                Button { } label: { GudiText("Secondary", 16, 600) }.buttonStyle(GudiButtonStyle(kind: .secondary))
                Button { } label: { GudiText("Pill 28", 15, 600) }.buttonStyle(GudiButtonStyle(kind: .pill))
                GudiText("Glass surface", 15, 500).padding(16).frame(maxWidth: .infinity, alignment: .leading).glassSurface()
                VStack(alignment: .leading, spacing: 8) { SkeletonBar(width: 220, height: 16); SkeletonBar(height: 12); SkeletonBar(width: 140, height: 12) }
                Image(systemName: "location").font(.system(size: 22)).frame(width: 60, height: 60)
                    .nameHold("Where am I", action: {}).padding(.top, 40)
            }
            .padding(16)
        }
        .gudiColors(night: night)
    }
}
#else
struct KitSheet: View { var body: some View { EmptyView() } }
#endif
