import SwiftUI

#if DEBUG
/// The people part's QA screen (qaRoute `people:<group>:<tab>`, `app/ios/qa/shots/people.txt`): the group sheet over a
/// plain background, with the pretend server's made-up people ("+group=<seed>"). DEBUG only.
struct PeopleQAScreen: View {
    let arg: String
    @Environment(\.ski) private var ski
    var body: some View {
        let p = arg.split(separator: ":").map(String.init)
        ZStack(alignment: .bottom) {
            ski.colors.snow.ignoresSafeArea()
            GroupSheet(groupId: p.first ?? "g1", initialTab: GroupTab(rawValue: p.count > 1 ? p[1] : ""))
                .padding(.top, 254)
        }
    }
}
#else
struct PeopleQAScreen: View { let arg: String; var body: some View { EmptyView() } }
#endif
