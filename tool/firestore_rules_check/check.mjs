// Checks firestore.rules on the Firestore emulator: the Account deletion
// rules and the reads they rely on. Run with `npm install && npm run check`
// from this folder (see docs/firestore-rules.md).
import { readFileSync } from 'node:fs';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import {
  doc,
  setDoc,
  deleteDoc,
  getDocs,
  collection,
  writeBatch,
  Timestamp,
} from 'firebase/firestore';

const env = await initializeTestEnvironment({
  projectId: 'demo-market-list',
  firestore: {
    rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8'),
    host: '127.0.0.1',
    port: 8080,
  },
});
const now = Timestamp.now();
const item = (createdBy) => ({
  name: 'Leche',
  quantity: null,
  checked: false,
  uncheckedAt: now,
  checkedAt: null,
  createdBy,
});

let failures = 0;
async function check(name, promise) {
  try {
    await promise;
    console.log('ok   ', name);
  } catch (error) {
    failures++;
    console.log('FAIL ', name, '-', error.message);
  }
}

// Users A and B each have a Personal Group with two Lists and an Item. A and
// B share a non-personal Group; C has a non-personal Group under their uid.
async function seed() {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    for (const uid of ['A', 'B']) {
      await setDoc(doc(db, `groups/${uid}`), { memberIds: [uid], personal: true, createdAt: now });
      await setDoc(doc(db, `groups/${uid}/lists/personal`), { name: 'Mi lista', createdAt: now });
      await setDoc(doc(db, `groups/${uid}/lists/second`), { name: 'Otra', createdAt: now });
      await setDoc(doc(db, `groups/${uid}/lists/personal/items/x`), item(uid));
    }
    await setDoc(doc(db, 'groups/shared'), { memberIds: ['A', 'B'], personal: false, createdAt: now });
    await setDoc(doc(db, 'groups/shared/lists/l'), { name: 'Compartida', createdAt: now });
    await setDoc(doc(db, 'groups/C'), { memberIds: ['C'], personal: false, createdAt: now });
  });
}

const a = env.authenticatedContext('A').firestore();
const b = env.authenticatedContext('B').firestore();
const c = env.authenticatedContext('C').firestore();
const signedOut = env.unauthenticatedContext().firestore();

await seed();
await check('A lists the Lists of their Personal Group', assertSucceeds(getDocs(collection(a, 'groups/A/lists'))));
await check("A can't list the Lists of B's Group", assertFails(getDocs(collection(a, 'groups/B/lists'))));
await check("A can't delete B's List", assertFails(deleteDoc(doc(a, 'groups/B/lists/personal'))));
await check("A can't delete B's Group", assertFails(deleteDoc(doc(a, 'groups/B'))));
await check("A can't delete B's Item", assertFails(deleteDoc(doc(a, 'groups/B/lists/personal/items/x'))));
await check("signed out, nobody can delete A's Group", assertFails(deleteDoc(doc(signedOut, 'groups/A'))));
await check("A can't delete a non-personal Group they belong to", assertFails(deleteDoc(doc(a, 'groups/shared'))));
await check("C can't delete a non-personal Group with their uid as ID", assertFails(deleteDoc(doc(c, 'groups/C'))));
await check("nobody can delete a Group that doesn't exist", assertFails(deleteDoc(doc(a, 'groups/nope'))));

// Account deletion in the app's order: Items, then Lists, then the Group.
await check('A deletes their Items', assertSucceeds((async () => {
  const batch = writeBatch(a);
  batch.delete(doc(a, 'groups/A/lists/personal/items/x'));
  await batch.commit();
})()));
await check('A deletes their Lists', assertSucceeds((async () => {
  const batch = writeBatch(a);
  batch.delete(doc(a, 'groups/A/lists/personal'));
  batch.delete(doc(a, 'groups/A/lists/second'));
  await batch.commit();
})()));
await check('A deletes their Personal Group', assertSucceeds(deleteDoc(doc(a, 'groups/A'))));
await check("after that, A can't write under the Group", assertFails(setDoc(doc(a, 'groups/A/lists/personal/items/y'), item('A'))));
await check("B's data is still readable by B", assertSucceeds(getDocs(collection(b, 'groups/B/lists'))));

await env.cleanup();
console.log(failures ? `${failures} FAILED` : 'ALL OK');
process.exit(failures ? 1 : 0);
