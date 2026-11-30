# iPhone I6 report: people (group sheet, invitation, me, meetups, lifts)

Branch `claude/ios-i6`. Everything is behind DEBUG QA routes (`QARoutes.swift`); the store build is unchanged. No edits to `AppModel`, `GudiApp`, `Shell/`, the kit or `server/`.

## Built
- **Rules (GudiDomain, tested on Linux):** `People/PeopleRules` (avatar colour index, first letter, what "me" opens, opening tab, places, circles, pasted code; fixture `tools/fixtures/people-rules.json`, read by Android `PeopleRulesFixtureTest` too), `Meet/MeetFlags` (fixture `meet-flag.json`, Android already read it), `Meet/MeetPrivacy` (PNG has no place), `Meet/NotifOffer`, `Lifts/LiftRules`.
- **Views (`Gudi/Group/Sheet/`):** `GroupSheet` (head, 4 tabs, swipe between tabs, offline/waiting/refused lines, skeleton, opening tab by dates) with `GroupPanes` (meetups with bell and swipe/two-tap delete, flights with small ticket cards, scores with places, members with approvals, 3-dot menu and two-tap red actions); `GroupGate` (R01); `Invitation` (R02 with pending and "already in the group"); `InviteView` (R07); `MeView` and `SignInPanel` (R08 to R10, delete-account page); `PeopleKit` (circles, rows, field, link).
- **Lifts (`Gudi/Lifts/LiftsViews.swift`):** lifts sheet, lift panel (places slot for I7), station sheet.
- **Meet:** `MeetShareView` (4x5 picture, needs the stage picture and projection from the shell owner), `NotifAsk` (U01 sheet, U03 off row, `ReminderPermission`).
- QA routes: `people`, `people-gate`, `people-join`, `people-invite`, `people-me`, `people-signin`, `people-lifts`, `people-lift`, `people-station`; shots in `app/ios/qa/shots/people.txt`.

## For the shell owner (entry views)
`GroupSheet(groupId:initialTab:onInvite:onClose:)`, `GroupGate(onCreate:onOpen:)`, `Invitation(code:onBack:onRetype:onJoined:)`, `InviteView(groupId:onBack:)`, `MeView(...)`, `SignInPanel(onDone:)`, `LiftsSheetView`, `LiftPanelView`, `StationSheetView`, `MeetShareView.write`, `NotifAskSheet`. The "+ meetup" pill rule is `MeetFlags.showsNewMeetupPill(groups:)`. `Reminders.sync` still asks the system by itself; skip that request when `ReminderPermission` is wired. The old group/join/account screens stay for the store build.

## Not done or not tested
- The meetup flag drawn on the mountain (stage side; the rule is ready) and the meeting-point "where" step restyle (`Meet/MeetScreen`, `MeetMap`).
- No device test, no VoiceOver pass beyond labels (I10), no Dynamic Type check at AX sizes.
- Strings: none missing.
