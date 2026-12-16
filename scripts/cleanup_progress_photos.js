#!/usr/bin/env node
/**
 * One-off cleanup for the retired Progress Photos feature.
 *
 * Removes:
 *   - Storage files under  progress_photos/<uid>/...
 *   - Firestore documents in every  users/<uid>/progress_photos  sub-collection
 *
 * DRY RUN by default: it only counts what it would delete.
 *
 * Setup (once):
 *   cd scripts && npm install firebase-admin
 *   Firebase console > Project settings > Service accounts > Generate new
 *   private key. Save it OUTSIDE this repo, e.g. ~/keys/gymbuddy-admin.json
 *
 * Usage:
 *   GOOGLE_APPLICATION_CREDENTIALS=~/keys/gymbuddy-admin.json \
 *     node cleanup_progress_photos.js --bucket <your-bucket>
 *   ...then, if the counts look right:
 *   GOOGLE_APPLICATION_CREDENTIALS=~/keys/gymbuddy-admin.json \
 *     node cleanup_progress_photos.js --bucket <your-bucket> --delete
 *
 * <your-bucket> is shown at the top of Firebase console > Storage, e.g.
 * tracking-ed1ba.firebasestorage.app or tracking-ed1ba.appspot.com.
 */
const admin = require('firebase-admin');

const args = process.argv.slice(2);
const doDelete = args.includes('--delete');
const bucketArg = args[args.indexOf('--bucket') + 1];
if (!args.includes('--bucket') || !bucketArg || bucketArg.startsWith('--')) {
  console.error('Pass --bucket <your-bucket> (see the comment at the top).');
  process.exit(1);
}

admin.initializeApp({ storageBucket: bucketArg });

async function cleanStorage() {
  const bucket = admin.storage().bucket();
  const [files] = await bucket.getFiles({ prefix: 'progress_photos/' });
  console.log(`Storage: ${files.length} file(s) under progress_photos/`);
  if (doDelete && files.length > 0) {
    await bucket.deleteFiles({ prefix: 'progress_photos/', force: true });
    console.log('Storage: deleted.');
  }
}

async function cleanFirestore() {
  const db = admin.firestore();
  const snap = await db.collectionGroup('progress_photos').get();
  // Only the app's own path: users/<uid>/progress_photos/<doc>
  const docs = snap.docs.filter((d) => d.ref.parent.parent?.parent?.id === 'users');
  console.log(`Firestore: ${docs.length} progress photo document(s)`);
  if (!doDelete) return;
  for (let i = 0; i < docs.length; i += 400) {
    const batch = db.batch();
    docs.slice(i, i + 400).forEach((d) => batch.delete(d.ref));
    await batch.commit();
  }
  console.log('Firestore: deleted.');
}

(async () => {
  console.log(doDelete ? 'DELETING (no undo)...' : 'Dry run: nothing will be deleted.');
  await cleanStorage();
  await cleanFirestore();
  if (!doDelete) console.log('Run again with --delete to remove them.');
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
