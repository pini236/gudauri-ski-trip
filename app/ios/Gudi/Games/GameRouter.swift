import SwiftUI
import GudiDomain

/// One game, by its id as on Android and the site (descent, school, fresh, merge, snowball). The games are full screen
/// with their own way back; each opens here.
struct GameScreen: View {
    let id: String

    var body: some View {
        // for the screenshots an id can carry a state after a space ("descent play", "snowball end"; "game:descent_play")
        let parts = id.split(separator: " ", maxSplits: 1).map(String.init)
        let qa = parts.count > 1 ? parts[1] : nil
        switch parts.first ?? "" {
        case "merge": MergeScreen()
        case "fresh": FreshSnowScreen()
        case "school": SchoolScreen()
        // the descent and the snowball fight: Games/Descent and Games/Snowball
        case "descent": DescentScreen(qa: qa)
        case "snowball": SnowballScreen(qa: qa)
        // the explaining game, in Hebrew only (the words and rules are Hebrew); with no games page tile yet it opens by `game:explain`
        case "explain": if ExplainStore.available(Strings.shared.lang) { ExplainScreen(qa: qa) } else { Soon(title: S.navGames) }
        // Yaniv with Assaf (Games/Yaniv); a plain entry for now, the games page is another session's
        case "yaniv": YanivScreen()
        default: Soon(title: S.navGames)
        }
    }
}
