import SwiftUI
import GudiDomain

#if DEBUG
/// The I8c QA screens (DEBUG only, reached from `QARoutes`): `dayrec3:<state>` with the states of `qa/shots/dayrec3.txt`.
/// The ridge opens the example day through the real loader. Empty outside the dayrec build.
struct DayRec3QAScreen: View {
    let arg: String
    #if DAYREC
    var body: some View {
        switch arg {
        case "ridge": DayRidgeLoader(start: 0, sample: true, onBack: {})
        case "ridge-strip": DayRidgeLoader(start: 0, sample: true, qaScrollTo: 50, onBack: {})
        default: EmptyView()
        }
    }
    #else
    var body: some View { EmptyView() }
    #endif
}
#endif
