# Ski-day upload, iPhone: behaviour accepted as designed (manager, 22.12.2026)

- A session that was there and is gone (signed out or deleted) is never replaced by a new anonymous one, so days waiting after that are not sent.
- A finished day with no analysis file waits until a screen computes it (the upload never writes the analysis).
- A recording that begins cancels the upload request in the air; only the one-time anonymous sign-in (under 1 KB) is left to finish, because cancelling it could leave a second identity behind.
