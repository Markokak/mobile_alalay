import { maskIdNumber } from '../utils/idNumber.js';
import { businessDateString } from '../utils/week.js';
import { isCardExpired } from './cardValidity.js';

/** Response shaping. Hashes and birthdates never leave through here. */

const idOf = (value) => (value?._id ?? value)?.toString() ?? null;
const iso = (date) => (date instanceof Date ? date.toISOString() : (date ?? null));

export function establishmentView(est) {
  return {
    id: idOf(est),
    name: est.name,
    branch: est.branch,
    branchCode: est.branchCode,
    businessType: est.businessType,
  };
}

/** Participating store as listed to cardholders: no id, username or hashes. */
export function participatingEstablishmentView(est) {
  return { name: est.name, branch: est.branch, businessType: est.businessType };
}

export function cashierView(cashier) {
  return { id: idOf(cashier), name: cashier.name };
}

export function userView(user) {
  return { id: idOf(user), role: user.role };
}

/** Beneficiary profile. The ID number is always masked here. */
export function cardholderProfileView(cardholder, bnpcWeek, now = new Date()) {
  return {
    idNumberMasked: maskIdNumber(cardholder.idNumber),
    cardType: cardholder.cardType,
    displayName: cardholder.displayName,
    barangay: cardholder.barangay,
    status: cardholder.status,
    // `YYYY-MM-DD` (Manila date), or null when the card has no expiry.
    expiryDate: businessDateString(cardholder.expiryDate),
    // True from the day after expiryDate, Asia/Manila.
    expired: isCardExpired(cardholder.expiryDate, now),
    claimedAt: iso(cardholder.claimedAt),
    bnpcWeek,
  };
}

/**
 * Transaction as seen by the establishment. Expects `cardholderId` populated
 * with `idNumber displayName` (falls back to nulls otherwise).
 */
export function establishmentTransactionView(tx) {
  const holder = tx.cardholderId && typeof tx.cardholderId === 'object' ? tx.cardholderId : null;
  return {
    id: idOf(tx),
    reference: tx.reference,
    cardholderIdNumberMasked: holder?.idNumber ? maskIdNumber(holder.idNumber) : null,
    cardholderName: holder?.displayName ?? null,
    cardType: tx.cardType,
    establishmentId: idOf(tx.establishmentId),
    cashierName: tx.cashierName,
    createdAt: iso(tx.createdAt),
    totalCentavos: tx.totalCentavos,
    discountCentavos: tx.discountCentavos,
    discountType: tx.discountType,
    itemCategories: tx.itemCategories ?? [],
    receiptStatus: tx.receiptStatus,
    cashierCorrected: tx.cashierCorrected ?? false,
    flags: tx.flags ?? [],
    receiptNumber: tx.receiptNumber ?? null,
    receiptImageUrl: tx.receiptImageUrl ?? null,
  };
}

/**
 * Transaction as seen by the cardholder: no cashier name, no flags.
 * Expects `establishmentId` populated with `name branch businessType`.
 */
export function beneficiaryTransactionView(tx) {
  const est = tx.establishmentId && typeof tx.establishmentId === 'object' ? tx.establishmentId : null;
  return {
    id: idOf(tx),
    reference: tx.reference,
    createdAt: iso(tx.createdAt),
    cardType: tx.cardType,
    establishment: est
      ? { name: est.name, branch: est.branch, businessType: est.businessType }
      : null,
    totalCentavos: tx.totalCentavos,
    discountCentavos: tx.discountCentavos,
    discountType: tx.discountType,
    itemCategories: tx.itemCategories ?? [],
    receiptStatus: tx.receiptStatus,
  };
}

export function announcementView(a) {
  return {
    id: idOf(a),
    title: a.title,
    body: a.body,
    targetCardType: a.targetCardType,
    barangay: a.barangay ?? null,
    source: a.source ?? null,
    createdAt: iso(a.createdAt),
  };
}
