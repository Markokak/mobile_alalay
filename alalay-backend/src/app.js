import cors from 'cors';
import express from 'express';
import { rateLimit } from 'express-rate-limit';
import helmet from 'helmet';

import { env } from './config/env.js';
import { errorHandler, notFoundHandler } from './middleware/errorHandler.js';
import { requestLogger } from './middleware/requestLogger.js';
import apiRouter from './routes/index.js';

const rateLimitBody = (message) => ({ error: { code: 'RATE_LIMITED', message } });

export function createApp() {
  const app = express();
  app.disable('x-powered-by');
  app.set('trust proxy', env.trustProxy);

  app.use(helmet());
  // Browsers only (Web Portal). The mobile apps send no Origin header.
  app.use(cors({ origin: env.corsOrigins }));
  if (!env.isTest) app.use(requestLogger);
  app.use(express.json({ limit: '100kb' }));

  const base = env.apiBasePath;

  app.use(
    `${base}/auth`,
    rateLimit({
      windowMs: 15 * 60 * 1000,
      limit: env.allowBypassAuth ? 300 : 30,
      standardHeaders: 'draft-8',
      legacyHeaders: false,
      message: rateLimitBody('Too many sign-in attempts. Try again later.'),
    }),
  );
  app.use(
    base,
    rateLimit({
      windowMs: 60 * 1000,
      limit: 300,
      standardHeaders: 'draft-8',
      legacyHeaders: false,
      skip: (req) => req.path.startsWith('/auth'),
      message: rateLimitBody('Too many requests. Slow down and try again.'),
    }),
  );

  app.use(base, apiRouter);
  app.use(notFoundHandler);
  app.use(errorHandler);
  return app;
}
