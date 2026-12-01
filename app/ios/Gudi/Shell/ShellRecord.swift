import SwiftUI

#if DAYREC
import GudiDomain

/// The ski day on the shell (I3 session 4, only in the `DAYREC` build): the recording pill under the top pill while a day records
/// (a tap opens the finish sheet), and the dock's record button with the running clock. The clock is read from the recorder's own
/// start, once a second; nothing is stored here.
enum ShellRecord {
    /// When the day started, or nil when nothing records.
    @MainActor static func since(_ r: DayRecorder?) -> Date? {
        if case .recording(let s, _)? = r?.state { return s }
        return nil
    }
    static func elapsed(since: Date, now: Date) -> String {
        DayRec.LiveNumbers.elapsed(ms: Int64(max(0, now.timeIntervalSince(since)) * 1000))
    }
}

struct ShellRecordPill: View {
    let since: Date
    let onTap: () -> Void
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { t in
            Button(action: onTap) { RecordingPill(elapsed: ShellRecord.elapsed(since: since, now: t.date)) }.buttonStyle(.plain)
        }
    }
}

/// The finish sheet: the long press, then the recorder stops and the sheet closes.
struct ShellFinishSheet: View {
    let onFinish: () -> Void
    var body: some View {
        VStack(spacing: 16) {
            HoldToFinish(onFinish: onFinish)
        }
        .padding(20)
    }
}

/// The dock's record button: the stop square and the clock while a day records.
struct ShellDockRecord: View {
    let since: Date?
    let action: () -> Void
    var body: some View {
        if let since {
            TimelineView(.periodic(from: .now, by: 1)) { t in
                RecordDockButton(elapsed: ShellRecord.elapsed(since: since, now: t.date), action: action)
            }
        } else {
            RecordDockButton(elapsed: nil, action: action)
        }
    }
}
#endif
