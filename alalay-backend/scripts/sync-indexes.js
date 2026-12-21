/**
 * Builds the indexes declared in the models (production runs with
 * autoIndex off). Also DROPS indexes that are not declared in a model, so
 * indexes added by hand in Atlas must be added to the model first.
 *
 *   npm run sync-indexes
 */
import { env } from '../src/config/env.js';
import { connectDb, disconnectDb } from '../src/db/connect.js';
import * as models from '../src/models/index.js';

async function main() {
  if (!env.mongodbUri) throw new Error('MONGODB_URI is not set.');
  await connectDb();
  const list = Object.values(models).filter((m) => typeof m?.syncIndexes === 'function');
  for (const model of list) {
    const dropped = await model.syncIndexes();
    const names = (await model.listIndexes()).map((i) => i.name);
    console.log(
      `${model.collection.collectionName}: ${names.join(', ')}` +
        (dropped.length ? ` (dropped: ${dropped.join(', ')})` : ''),
    );
  }
}

main()
  .catch((err) => {
    console.error('sync-indexes failed:', err.message);
    process.exitCode = 1;
  })
  .finally(() => disconnectDb());
