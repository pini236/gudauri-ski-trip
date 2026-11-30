# iPhone strings, wording ready but NOT entered (content session, 30.11.2026)

Enter only after the manager writes that Pini approved the iPhone adaptation boards. Source list: `design/handoff/2026-11-30-ios-adaptation/README.md`, "New strings for content". Key names are proposals; the iOS builder reads them as `S.*`.

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.ds_saved_ios` | נשמר בתמונות | Saved to Photos | Сохранено в «Фото» | შენახულია ფოტოებში |
| `app.la_run_n` {n} | ירידה {n} | Run {n} | Спуск {n} | დაშვება {n} |
| `app.la_top_day` {v} | מרבית היום {v} קמ״ש | Top speed today {v} km/h | Максимум за день {v} км/ч | დღის მაქსიმუმი {v} კმ/სთ |
| `app.la_lift_left` {n} | עוד כ-{n} דק׳ | About {n} min left | Ещё около {n} мин | დარჩა დაახლოებით {n} წთ |

Notes:
- `app.ds_saved` ("נשמר בגלריה") stays for Android; the iPhone says "Photos" ("תמונות") because that is the app's name there.
- Lock-screen lines are short on purpose (Live Activity width); the minutes line is not a plural form because "דק׳" is an abbreviation and the number is always shown with it.
- Everything else on the lock screen reuses existing keys (listed in the designer's README).
