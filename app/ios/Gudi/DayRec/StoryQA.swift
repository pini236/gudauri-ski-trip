import SwiftUI

#if DEBUG
/// The I9 QA screens (DEBUG only, reached from `QARoutes`): `story:<state>` with the states of `qa/shots/story.txt`. They open
/// the example day through the real story flow. Empty outside the dayrec build.
struct StoryQAScreen: View {
    let arg: String
    #if DAYREC
    var body: some View {
        StoryFlow(start: 0, sample: true, playFrom: playFrom, shareAtOnce: share, onSeeMountain: {}, onBack: {})
    }
    private var playFrom: Int? {
        switch arg { case "player": 0; case "player-2": 1; case "finale": 99; default: nil }
    }
    private var share: Bool? {
        switch arg { case "share-photo": false; case "share-video": true; default: nil }
    }
    #else
    var body: some View { EmptyView() }
    #endif
}
#endif
