# Firebase (Firestore + Firebase Auth) as the backend

Lists are shared between people and edited in supermarkets with poor connectivity, so the app needs real-time sync and full offline support with a pending-write queue. We chose Firebase: Firestore gives offline persistence and real-time listeners out of the box with first-class Flutter support (FlutterFire), and Firebase Auth covers Google Sign-In now and Sign in with Apple later. Concurrent offline edits to the same Item resolve as last-write-wins, which is acceptable for a shopping list.

## Considered Options

- **Supabase (Postgres)**: models Groups/members/Lists relationally and avoids Google lock-in, but offline support and a sync queue would have to be built by hand.
- **Own server**: full control, but far more work plus hosting, with sync still to build.

## Consequences

- Access control for Groups (phase 2) lives in Firestore security rules, not relational queries.
- Moving off Firebase later means rewriting data access, auth and sync.
