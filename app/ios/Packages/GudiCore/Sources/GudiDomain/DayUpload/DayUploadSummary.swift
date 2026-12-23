import Foundation

/// The day summary (server/CONTRACT.md, "Ski-day day summaries"), from a finished day's journal and analysis file.
/// PENDING: the mapping follows the shared rule (tools/dayrec/summary.py, tools/fixtures/dayrec-summary.json), which the
/// Android builder owns and has not pushed yet. Until it is here nothing is made; this branch is not for merging.
public enum DayUploadSummary {
    public static func make(_ day: DayJournal.Day, analysis: Data) -> JSON? { nil }
}
