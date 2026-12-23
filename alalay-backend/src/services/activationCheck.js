import { Cardholder, User } from '../models/index.js';
import { forbidden, unprocessable } from '../utils/httpError.js';
import { isValidIdNumber, normalizeIdNumber } from '../utils/idNumber.js';

/**
 * Decides whether a Beneficiary App account may be activated. This is the only
 * place that decides it: both activation requests call it. If the group adds
 * another check (for example something only the cardholder knows), it goes
 * here, with its new value sent by the app in both requests.
 *
 * Today the check is the scanned card alone: the ID number in its QR code
 * must belong to a card the office registered, with status `active`. An
 * active card past its expiry date may still activate, so its cardholder can
 * see the expiry date and past purchases.
 *
 * The errors say only what is wrong with the card or account, nothing about
 * the person. A refused card is not stored or logged.
 *
 * Returns the cardholder.
 */
export async function checkActivation({ idNumber: raw }) {
  const idNumber = normalizeIdNumber(raw);
  const cardholder = isValidIdNumber(idNumber) ? await Cardholder.findOne({ idNumber }) : null;
  if (!cardholder) throw unprocessable('CARD_NOT_REGISTERED', 'This card is not registered.');
  if (cardholder.status === 'revoked') {
    throw unprocessable('CARD_REVOKED', 'This card was revoked.');
  }
  if (cardholder.status !== 'active') {
    throw unprocessable('CARD_INACTIVE', 'This card is not active.');
  }

  const deactivated = await User.exists({
    cardholderId: cardholder._id,
    role: 'cardholder',
    status: { $ne: 'active' },
  });
  if (deactivated) {
    throw forbidden('ACCOUNT_DEACTIVATED', 'The office deactivated this account.');
  }
  return cardholder;
}
