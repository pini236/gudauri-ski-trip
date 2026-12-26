import SwiftUI
import GudiDomain

/// "Delete everything", the last line of the list by date (boards DD90 to DD96): the look of the delete line of one recording, two taps. The
/// rules and the files are `DeleteEverything.swift` in GudiDomain.
struct DeleteAllLine: View {
    let recording: () -> Bool
    /// The line grew: the list scrolls it fully into view.
    let onArmed: () -> Void
    let onDelete: () -> Void
    @Environment(\.ski) private var ski
    @Environment(\.accessibilityVoiceOverEnabled) private var voice
    @AccessibilityFocusState private var focused: Bool
    @State private var taps = DeleteAllTaps()

    var body: some View {
        let sure = taps.armed
        Button(action: tap) {
            GudiText(sure ? S.appDaysDeleteAllSure : S.appDaysDeleteAll, 15, 700).foregroundStyle(sure ? .white : ski.colors.red)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14).padding(.vertical, 12).frame(maxWidth: .infinity, minHeight: 48)
                .background(sure ? Color(rgb: 0xD1342B) : .clear, in: RoundedRectangle(cornerRadius: 16, style: .continuous)).contentShape(Rectangle())
        }
        .buttonStyle(.plain).padding(.top, 6)
        .accessibilityFocused($focused)
        // with VoiceOver there is no timer: the line rests when the focus leaves it
        .onChange(of: focused) { _, on in if !on, voice { taps.rest() } }
        .onDisappear { taps.rest() }
        .task(id: sure && !voice) {
            guard sure, !voice, !hold else { return }
            try? await Task.sleep(for: .seconds(DeleteAllTaps.rests))
            if !Task.isCancelled { taps.rest() }
        }
        #if DEBUG
        .task { await qa() }
        #endif
    }

    private func tap() {
        switch taps.tap(at: ProcessInfo.processInfo.systemUptime, recording: recording()) {
        case .armed: Fx.shared.tick(0.3); onArmed(); say()
        case .delete: Fx.shared.tick(0.4); onDelete()
        case .ignored, .refused: break
        }
    }

    /// The words changed under VoiceOver's focus: said aloud, so that nobody repeats the double tap thinking nothing happened. After the
    /// tap's own sound, which would cut it.
    private func say() {
        guard voice else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))
            if taps.armed { UIAccessibility.post(notification: .announcement, argument: S.appDaysDeleteAllSure) }
        }
    }

    #if DEBUG
    /// The screenshots' own (`all=armed`: the first tap, and the line stays; `all=gone`: both taps, on made-up recordings).
    private var ask: String? { UserDefaults.standard.string(forKey: "qa.all") }
    private var hold: Bool { ask != nil }

    private func qa() async {
        guard ask == "armed" || ask == "gone", UserDefaults.standard.string(forKey: "qa.bydate") != nil else { return }
        tap()
        guard ask == "gone" else { return }
        try? await Task.sleep(for: .seconds(DeleteAllTaps.ignores + 0.1))
        if !Task.isCancelled { tap() }
    }
    #else
    private var hold: Bool { false }
    #endif
}

extension DaysByDate {
    /// A day is being recorded now; `rec=1` says so for the screenshots of the list.
    @MainActor static func recording(_ model: AppModel) -> Bool {
        #if DEBUG
        if UserDefaults.standard.string(forKey: "qa.rec") != nil { return true }
        #endif
        return model.dayRecorder?.recording == true
    }
}

extension DayStore {
    /// The user's "Delete everything": every recording and the history (`RecordingDelete.everything`), the last shared video and the open
    /// question about a cut recording. False, and nothing is touched, while a day is being recorded.
    @MainActor static func deleteEverything(_ dir: URL, model: AppModel) -> Bool {
        let starts = (try? DayStore(dir: dir))?.days().map(\.start) ?? []
        guard RecordingDelete.everything(dir: dir, recording: DaysByDate.recording(model),
                                         hasSession: GroupService.shared.serverClient?.userId() != nil) else { return false }
        try? FileManager.default.removeItem(at: ShareVideo.file)
        // a result or a count that was being worked out meanwhile is written after it: the same again, behind it
        Task { await DayEngine.shared.forgetAll(starts, dir: dir) }
        if let rec = model.dayRecorder, rec.isCut, (try? DayStore(dir: DayRecorder.folder))?.interrupted() == nil { rec.dismissState() }
        DayUploadCenter.shared.kick()
        return true
    }
}

extension DayEngine {
    func forgetAll(_ starts: [Int64], dir: URL) { RecordingDelete.everythingAgain(starts, dir: dir) }
}
