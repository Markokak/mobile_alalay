import { createApp } from './app.js';
import { assertStartupConfig, env } from './config/env.js';
import { connectDb, disconnectDb } from './db/connect.js';

function bypassWarning() {
  const line = '!'.repeat(72);
  console.warn(
    [
      line,
      '!!  ALLOW_BYPASS_AUTH=true: ANY username/password is accepted.',
      '!!  Development and testing only. Never expose this server publicly.',
      '!!  Set ALLOW_BYPASS_AUTH=false to require real credentials.',
      line,
    ].join('\n'),
  );
}

async function main() {
  try {
    assertStartupConfig();
  } catch (err) {
    console.error(err.message);
    process.exit(1);
  }
  if (env.allowBypassAuth) bypassWarning();

  await connectDb();
  console.log(`MongoDB connected (database "${env.mongodbDbName}").`);

  const app = createApp();
  const server = app.listen(env.port, () => {
    console.log(`ALALAY API listening on port ${env.port}, base path ${env.apiBasePath}`);
  });

  let shuttingDown = false;
  const shutdown = (signal) => {
    if (shuttingDown) return;
    shuttingDown = true;
    console.log(`${signal} received, shutting down...`);
    const force = setTimeout(() => process.exit(1), 10_000);
    force.unref();
    server.close(async () => {
      await disconnectDb().catch(() => {});
      process.exit(0);
    });
  };
  process.on('SIGINT', () => shutdown('SIGINT'));
  process.on('SIGTERM', () => shutdown('SIGTERM'));
}

main().catch((err) => {
  console.error('Startup failed:', err.message);
  process.exit(1);
});
