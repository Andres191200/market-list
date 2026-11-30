# Phase 1 planning decisions

Outcome of the phase 1 grilling session (2026-11-27 → 2026-11-29). Input for `/to-spec`. Domain terms follow [GLOSSARY.md](../../GLOSSARY.md); backend choice is [ADR-0001](../adr/0001-firebase-as-backend.md).

## Product

- **Name shown to users**: "Lista del super". **Application ID**: `io.github.andres191200.marketlist` (replaces the scaffolded `com.marketlist.market_list`; permanent once published).
- **Platforms**: Android now, iOS later (needs a Mac with Xcode). Linux and web were removed.
- **UI language**: Spanish only, strings inline (no i18n setup). Everything else (code, specs, docs, issues) is English.
- **Goal**: publish on Google Play first, App Store later.

## Roadmap

- **Phase 1 (MVP)**: one List per person, synced with Firebase, Google Sign-In, offline support. This document.
- **Phase 2**: Groups with invitation links; several Lists per Group; members add Items and check them off. Phase 1 must be built knowing this is coming (see "Data model").
- **Later, unplanned**: an LLM feature (idea: photo of a purchase receipt). Also candidates: catalog, categories, prices.

## Auth

- Google Sign-In via Firebase Auth. No guest/anonymous mode.
- Launch screen when signed out: app name + "Continuar con Google". The app can't be used without signing in.
- Sign in with Apple will be required when iOS ships (App Store rule when offering third-party login). Not in phase 1.

## Data model

- On first sign-in the app creates a **Personal Group** (the user as its only member) containing one List named **"Mi lista"**. The Personal Group isn't visible in the phase 1 UI; it exists so phase 2 adds members and Lists without migrating data.
- An **Item** is a free-text name plus an optional free-text quantity (e.g. "Leche" / "2 litros"). No catalog, categories or prices.

## List screen

- Each screen shows exactly **one List**. Its name is the app bar title ("Mi lista"). In phase 2 the user switches Lists from the drawer; every action on the screen applies to the List shown. Lists can't be renamed in phase 1.
- **App bar**: List name, offline indicator, "+" button, ⋮ menu (contains "Limpiar lista").
- **Row layout**: checkbox · name (+ quantity) · pencil icon · red trash icon. Explicit one-tap icons instead of gestures: no swipe, no long-press.

### Ordering: newest always on top

- Unchecked section: most recently added first.
- Checked section (below unchecked): most recently checked first.
- Unchecking an Item puts it first among the unchecked Items.
- No manual reordering in the MVP.

### Adding

- Tapping "+" reveals an input row at the **top** of the List (name field + small quantity field) and opens the keyboard.
- Enter adds the Item, which appears right below the input row. The row stays open and empty for the next Item.
- The row closes on tap outside or Back.
- **Duplicates**: if an Item with the same name already exists (checked or not), show a warning like *"Leche ya está en la lista"*, don't add it, and keep the text in the field. Compare ignoring case, accents and leading/trailing spaces. Expected to change after real-phone testing.

### Checking

- Tapping the checkbox **or** the Item's text toggles checked.
- A Checked Item gets a **red strikethrough line, vertically centred, across the text** (use the theme's error red so it works in light and dark).
- A Checked Item must not vanish abruptly: **animate it moving down** to the top of the checked section, so the user sees where it went. Unchecking animates it back to the top of the unchecked section.

### Editing

- The pencil makes the name **and** quantity editable in place within the row, cursor in the name. The pencil becomes a ✓.
- Save with Enter or ✓. An empty name isn't saved; the previous value comes back.
- Tapping the text does not edit (it checks the Item).

### Deleting and clearing

- **Delete one Item** (red trash): immediate, with a snackbar offering "Deshacer". No modal.
- **Clear checked** ("Limpiar comprados"): text button in the header of the checked section, visible only when there are Checked Items. Confirmation modal.
- **Clear list** ("Limpiar lista"): in the ⋮ menu. Removes every Item; the List remains. Confirmation modal.

## Offline

- Fully usable offline (add, check, edit, delete). Changes queue and sync when the connection returns. Concurrent edits to the same Item: last write wins.
- **Offline indicator**: a crossed-out cloud icon in the app bar while offline or while there are unsynced changes. It disappears once everything is synced.
- Pending changes survive closing the app (Firestore's on-disk cache) but only sync the next time the app is open with connectivity. **No background sync in the MVP**, an accepted limitation.

## Drawer (hamburger menu)

- Header: the user's Google name and photo.
- **Theme switch** (light/dark): starts in the system mode; once toggled, the choice is stored on that device only (not synced to the account).
- **"Cerrar sesión"**: if there are unsynced changes, show a modal like *"Tenés cambios sin sincronizar. Si cerrás sesión ahora, se van a perder"* with "Cancelar" / "Cerrar sesión igual". This is an edge case: most users close the app and never sign out.
- **"Eliminar cuenta"**: see below.
- In phase 2 the drawer also lists the user's Groups and their Lists.

## Account deletion (separate issue, required before publishing)

Required by Google Play for apps with accounts: an in-app path plus a web resource for requesting deletion (also needed in the Play Console Data safety form).

- **In-app**: "Eliminar cuenta" in the drawer → modal explaining what gets deleted (Personal Group, List, Items) → Google re-authentication (Firebase requires recent login) → delete the data and the auth user → back to the sign-in screen.
- **Web**: a GitHub Pages page explaining how to request deletion by email, for users who uninstalled the app.
- How deletion affects shared Groups is a phase 2 question.

## Look and feel

- Material 3 with a green seed color, following the system light/dark mode, plus the manual switch in the drawer.

## Technical

- **Backend**: Firebase (Firestore + Firebase Auth), see ADR-0001.
- **Environments**: two Flutter flavors, `dev` and `prod`, each with its own Firebase project, set up from the start.
- **Crash reporting**: Firebase Crashlytics, `prod` only. No Analytics. Route error reporting through a single seam so switching to Sentry later stays cheap.
- **State management**: Riverpod.
- **Structure**: feature-first `lib/features/<feature>/` (e.g. `auth/`, `list/`, `settings/`), each separating Firestore data access from UI. Phase 2 adds `groups/`, `invitations/`.
- **Tests**: unit tests for logic (duplicate detection, ordering), widget tests against `fake_cloud_firestore`. No device/integration tests yet.
- **CI**: GitHub Actions running `flutter analyze` and `flutter test` on every PR.

## Path to Google Play

1. Privacy policy hosted on GitHub Pages (required for apps with login), next to the account deletion page.
2. Release to the **internal testing** track with the user and family as testers, using the signed `prod` build.
3. Check in the Play Console whether a closed test with testers is required before production (believed to apply to new personal developer accounts; verify at that point).
4. Promote to production once phase 1 works well on real phones.
