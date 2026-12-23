/**
 * Receipts whose values nobody has confirmed: the photo stayed unclear, or the
 * cashier reported a wrong value. What the photo gave stays in the database for
 * the reviewer. Until the review is done the apps get no values and nothing is
 * added up, so a wrong amount is never shown as a real one.
 */
const UNCONFIRMED_REASONS = ['unclear', 'wrongValues'];

export const UNCONFIRMED_VALUES = Object.freeze({
  receiptStatus: 'needsReview',
  reviewReasons: { $in: UNCONFIRMED_REASONS },
});

function hasUnconfirmedValues(tx) {
  return (
    tx.receiptStatus === 'needsReview' &&
    (tx.reviewReasons ?? []).some((reason) => UNCONFIRMED_REASONS.includes(reason))
  );
}

/** The values of a receipt as the apps may show them. `null` = not known yet. */
export function receiptValues(tx) {
  if (hasUnconfirmedValues(tx)) {
    return { totalCentavos: null, discountCentavos: null, discountType: null, itemCategories: [] };
  }
  return {
    totalCentavos: tx.totalCentavos ?? null,
    discountCentavos: tx.discountCentavos ?? null,
    discountType: tx.discountType ?? null,
    itemCategories: tx.itemCategories ?? [],
  };
}
