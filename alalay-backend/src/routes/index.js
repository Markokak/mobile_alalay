import { Router } from 'express';

import { env } from '../config/env.js';
import { dbState } from '../db/connect.js';
import announcements from './announcements.js';
import auth from './auth.js';
import beneficiary from './beneficiary.js';
import cards from './cards.js';
import establishments from './establishments.js';
import transactions from './transactions.js';

const router = Router();

router.get('/health', (_req, res) => {
  const db = dbState();
  res.status(db === 'connected' ? 200 : 503).json({
    status: db === 'connected' ? 'ok' : 'degraded',
    db,
    authMode: env.allowBypassAuth ? 'bypass' : 'password',
    time: new Date().toISOString(),
  });
});

router.use('/auth', auth);
router.use('/establishments', establishments);
router.use('/cards', cards);
router.use('/transactions', transactions);
router.use('/beneficiary', beneficiary);
router.use('/announcements', announcements);

export default router;
