# Firestore security rules

The rules live in [`firestore.rules`](../firestore.rules) and are wired into
[`firebase.json`](../firebase.json) (`firestore.rules`), so the Firebase CLI
deploys them. Both Firebase projects use the same rules.

## What they enforce (phase 1)

- A Group, and the Lists and Items under it, can only be read and written by a
  signed-in user whose uid is in the Group's `memberIds`.
- A user can read their own Personal Group (`groups/{uid}`) even before it
  exists, since the Personal Group bootstrap checks whether to create it.
- The only Group a user can create is their own Personal Group: document ID
  equal to their uid, `memberIds == [uid]`, `personal == true`, and only the
  fields `memberIds`, `personal`, `createdAt`.
- A Group can be written again (the bootstrap's offline fallback) only with the
  same `memberIds` and `personal`; a List only with the same `name`. Groups
  can't be queried; the Lists of a Group can be, by its members.
- Account deletion: a user can delete their own Personal Group (document ID
  equal to their uid, `personal == true`, their uid in `memberIds`), and a
  member can delete a Group's Lists. No other Group can be deleted. The List
  rules read the Group, so the app deletes the Items, then the Lists, then the
  Group. How deleting an account affects a shared Group is a phase 2 question.
- Items must have exactly `name` (non-empty string of at most 120 UTF-16 code
  units; the app itself stops at 30 characters), `quantity` (an int from 1 to
  99, or null), `checked` (bool), `uncheckedAt` (timestamp), `checkedAt` (timestamp or
  null) and `createdBy` (string). A new Item's `createdBy` must be the
  signed-in user, and an update can't change it.

Note for phase 2: restoring (undo) a deleted Item re-creates it with its
original `createdBy`, so undoing the deletion of another member's Item would be
rejected. Revisit the `createdBy` check on create when Groups get more members.

## Deploying

Requires the Firebase CLI (`npm install -g firebase-tools`) and an account
with access to both projects. From the repo root:

```sh
firebase login
firebase deploy --only firestore:rules --project market-list-dev-6d584
firebase deploy --only firestore:rules --project market-list-prod
```

Deploy to `dev` first, run the checks below, then deploy to `prod`.

## Manual verification against `dev`

In the app (`dev` flavor) after deploying to `dev`:

1. Sign in with an account that has never used `dev` (or delete its
   `groups/{uid}` document and `lists/personal` subcollection first). "Mi lista"
   opens with no error, and the Firestore console shows `groups/{uid}` and
   `groups/{uid}/lists/personal`.
2. Sign out and sign in again: the same List opens.
3. Add an Item with and without a quantity, check it, uncheck it, edit it
   (including clearing the quantity), delete it and undo, then use
   "Limpiar comprados" and "Limpiar lista" with several Items. Every change
   sticks, the crossed-out cloud goes away once online, and `dev` logs no
   `permission-denied` errors.
4. Turn on airplane mode, sign in or reopen the app, add Items, then reconnect:
   everything syncs without errors.

In the Firebase console, Firestore > Rules > Rules Playground for the `dev`
project (authenticated, provider `google.com`):

5. As uid `A`, `get` `/groups/A` when it doesn't exist: allowed.
6. As uid `B`, `get` `/groups/A` and
   `/groups/A/lists/personal/items/anything`: denied.
7. As uid `A` (with `/groups/A` existing), `create`
   `/groups/A/lists/personal/items/x` with an empty `name`, with a numeric
   `quantity`, or with `createdBy` set to another uid: denied. The same
   document with `name: "Leche"`, `quantity: null`, `checked: false`,
   `uncheckedAt` set to a timestamp, `checkedAt: null` and `createdBy: "A"`:
   allowed.
8. As uid `A`, `update` `/groups/A` with `memberIds: ["A", "B"]`: denied.
9. As uid `A`, `create` `/groups/B`: denied.
10. As uid `A`, `delete` `/groups/B` and `/groups/B/lists/personal`: denied.
11. As uid `A`, `delete` a Group `A` belongs to whose `personal` is `false`:
    denied.
12. As uid `A`, `delete` `/groups/A/lists/personal`, then `/groups/A`:
    allowed.

In the app (`dev` flavor), "Eliminar cuenta" in the drawer removes
`groups/{uid}` with its Lists and Items, and the user under Authentication;
`dev` logs no `permission-denied` errors.

### On the emulator

The same allow/deny cases can be checked locally, without touching `dev`,
with the Firestore emulator (`firebase emulators:exec --only firestore
--project demo-market-list "<script>"`) and a script using
[`@firebase/rules-unit-testing`](https://www.npmjs.com/package/@firebase/rules-unit-testing)
that seeds two users' Personal Groups and a non-personal Group, then asserts
each case above.
