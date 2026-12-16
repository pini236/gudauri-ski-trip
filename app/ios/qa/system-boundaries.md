# נקודות המגע עם המערכת באייפון

**הכלל:** סגירה (closure) שמועברת ל-API של המערכת, והמערכת קוראת לה בחזרה על תור או שרשור משלה, נבנית בפונקציה `nonisolated static`, לא בתוך מחלקה או פונקציה של `@MainActor`. סגירה שנבנתה שם יורשת את בידוד ה-MainActor, ו-Swift 6 בודק בזמן ריצה שהיא רצה על התור הראשי; אם המערכת קוראת לה מתור אחר, האפליקציה קורסת (`EXC_BREAKPOINT`, `dispatch_assert_queue`). זה מה שקרה בבנייה 55 (TestFlight, 14.11.2026): מטפל מד התאוצה בהקלטה. הסימולטור אין בו מד תאוצה, ולכן `ios.yml` לא תפס.

**לכל נקודה למטה:** מי קורא, על איזה תור, ומה המצב.

| נקודה | קובץ | התור שבו המערכת קוראת | המצב |
|---|---|---|---|
| מטפל מד התאוצה (`CMMotionManager`) | `DayRec/DayRecorder.swift`, `accelHandler` | `motionQueue` (לא ראשי) | **תוקן** (14.11.2026): `nonisolated static`; `AccelWindow` ב-`GudiDomain`, עם בדיקה מתור צדדי |
| סיום בקשת דיוק מדויק (`requestTemporaryFullAccuracyAuthorization`) | `DayRec/DayRecorder.swift`, `accuracyDone` | לא מובטח ראשי | **תוקן**: `nonisolated static`, חוזר ל-MainActor ב-`Task` |
| מנהל המיקום, ה-delegate (`CLLocationManagerDelegate`) | `DayRec/DayRecorder.swift`, `Map/WhereAmI.swift` | התור של היצירה (ראשי), אבל לא מובטח | תקין: השיטות `nonisolated`, ורק ערכים פשוטים עוברים ל-MainActor ב-`Task` |
| כיוון המצפן בכרטיס הרחוק (`CLLocationManagerDelegate`, `didUpdateHeading`) | `Shell/FarCard.swift`, `HeadingSource` | התור של היצירה (ראשי), אבל לא מובטח | תקין: השיטה `nonisolated`, ורק ערך פשוט עובר ל-MainActor ב-`Task` |
| כניסה עם אפל (`ASAuthorizationController`) | `Account/SignIn.swift`, `resumer` | ראשי בפועל, לא מובטח | **הוקשח**: `nonisolated static` |
| כניסה עם גוגל (`ASWebAuthenticationSession`) | `Account/SignIn.swift`, `webDone` | ראשי בפועל, לא מובטח | **הוקשח**: `nonisolated static` |
| טיימר השליחה של המדידה (`Timer`) | `App/Telemetry.swift`, `tick` | ה-run loop של השרשור שיצר אותו (ראשי) | **הוקשח**: `nonisolated static` |
| סוקט הזמן האמיתי (`URLSessionWebSocketTask`) | `Group/GroupService.swift`, `WebSocket` | תור של `URLSession` | תקין: המחלקה לא מבודדת (`@unchecked Sendable`), הסגירות שלה לא יורשות MainActor |
| צליל המשחקים (`AVAudioSourceNode`) | `Games/Common/Synth.swift` | שרשור הצליל בזמן אמת | תקין: `Synth` לא מבודד, והסגירה לא נוגעת במצב מבודד |
| התראות (`UNUserNotificationCenterDelegate`) | `Meet/Reminders.swift`, `Delegate` | תור של המערכת | תקין: שיטות `async` במחלקה לא מבודדת, וחזרה ל-MainActor דרך `MainActor.run` |
| מסך המפה ב-Metal (`MTKViewDelegate`) | `Map3D/Map3DEngine.swift` | הראשי (ה-`MTKView` מציירת על הראשי) | תקין: `@preconcurrency`, רץ על הראשי |
| Live mountain: command buffer end, memory warning, back to front (I-67, 9.12.2026) | `Stage/LiveStage.swift`, `LiveMetal.watch`, `LiveStageModel.reporter`, `observe` | Metal's own thread (`addCompletedHandler`); the notification centre on `.main` | Built: `nonisolated static`; the Metal handler hops to the main queue with `DispatchQueue.main.async`, then `MainActor.assumeIsolated` |
| שעון פריימים (`CADisplayLink`) | `Games/*` | הראשי (`add(to: .main)`) | תקין: `@objc selector`, לא סגירה |
| `Task.detached` (חישובים כבדים) | כמה קבצים | מאגר השרשורים | תקין: הסגירה לא מבודדת ולא נוגעת במצב מבודד |
| `Activity` (Live Activity) | `DayRec/DayLive.swift` | `async`, בתוך `Task` | תקין: אין סגירה שמועברת למערכת |
| גיליון המוצר של StoreKit (`SKStoreProductViewController`, כפתורי הקופה בכרטיס הסקי) | `Skipass/OfficeButtons.swift`, `StoreProductPresenter` (`Delegate` ו-`loaded()`) | ראשי בפועל, לא מובטח | **נבנה** (I5): `nonisolated`, הסגירה `@MainActor @Sendable` וחוזרת ב-`Task`; סגירת הטעינה פועלת רק בכישלון (I5b): `nonisolated static`, חוזרת ב-`Task { @MainActor }`, סוגרת את הדף הריק ופותחת את קישור החנות; שום תוצאה לא נרשמת. **(5.12.2026, GUDI-IOS-1)** הדף מוצג בהצגה מודאלית של UIKit ולא כילד של גיליון SwiftUI: כילד, סגירת המארח זורקת `SKUnsupportedPresentationException` ומקריסה |
| Live camera player, the web view delegates (`WKNavigationDelegate`, `WKUIDelegate`: `decidePolicyFor`, `createWebViewWith`, `didFail*`) | `Useful/CamsScreen.swift`, `CamWebPlayer.Coord` | The main queue by design: WebKit calls its delegates on the main thread, and `WKWebView`, `WKNavigationAction` and both protocols are `@MainActor` in the iOS SDK (Swift 6 checks it at compile time) | OK (15.12.2026, I-W7): `Coord` stays `@MainActor` (`nonisolated` would not compile against the SDK's `@MainActor` types); no closure is handed to the system; it touches only `UIApplication.open` and the screen's `failed` closure, both on the main actor. Listed in `tools/ios-isolation-baseline.txt` as main by design; a side-queue test does not apply (the SDK does not let these be called off the main actor) |
| Push (M-16, 16.12.2026): the APNs token and the alert tap (`UIApplicationDelegate` `didRegisterForRemoteNotificationsWithDeviceToken`, `didFail...`, `didFinishLaunching`; the tap and `willPresent` through the reminders' `Delegate`) | `Push/PushCenter.swift`, `PushAppDelegate`; `Meet/Reminders.swift`, `Delegate` | UIKit calls the app delegate on the main thread (the protocol is `@MainActor` in the SDK); the notification delegate as above | OK: the app delegate only turns the token into hex and hops with `Task { @MainActor }`; the tap reads the payload's group id in the non-isolated `Delegate` and enters the main actor through `MainActor.run`. `PushTokens` (an actor) calls `PushCenter.saveToken`, a `nonisolated static` function. The token is never printed |
| `URLSession.shared.data` / `dataTask` | `Weather`, `StatusSource`, `Telemetry`, `Http` | `async`, או בלי סגירה | תקין |

**בדיקות:** `SystemBoundaryTests` (`Packages/GudiCore/Tests/GudiDomainTests`) מפעילות את `AccelWindow` ואת דפוס ה-`nonisolated static` מתור צדדי. **מה שחסר:** בדיקה שמפעילה את המטפלים שבקוד האפליקציה עצמו (כמו `accelHandler`) דורשת יעד בדיקות של האפליקציה (`project.yml` ו-`ios.yml`, אצל איש ה-DevOps); עד אז הכלל הזה והרשימה הזו הם ההגנה, וכלל אוטומטי (grep) בבנייה מוצע לאיש ה-DevOps.

**כשמוסיפים נקודה חדשה:** מוסיפים לה שורה כאן.
