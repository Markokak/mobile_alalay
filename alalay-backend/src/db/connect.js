import mongoose from 'mongoose';

import { env } from '../config/env.js';

mongoose.set('strictQuery', true);

export async function connectDb(uri = env.mongodbUri) {
  await mongoose.connect(uri, {
    dbName: env.mongodbDbName,
    // Production builds indexes with `npm run sync-indexes` instead.
    autoIndex: !env.isProduction,
    serverSelectionTimeoutMS: 10_000,
  });
  return mongoose.connection;
}

export async function disconnectDb() {
  await mongoose.disconnect();
}

const STATES = ['disconnected', 'connected', 'connecting', 'disconnecting'];

export function dbState() {
  return STATES[mongoose.connection.readyState] ?? 'unknown';
}
