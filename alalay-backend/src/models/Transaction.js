import mongoose from 'mongoose';

const { Schema } = mongoose;

export const REFERENCE_PATTERN = /^ALY-\d{2}-\d{7}$/;
export const DISCOUNT_TYPES = ['twenty', 'five', 'mixed'];

/**
 * Why staff must review a receipt:
 * - `mixed`: it has both a 5% and a 20% discount.
 * - `unclear`: the photo was still unclear after a rescan.
 * - `wrongValues`: the cashier found a wrong value even after a rescan.
 */
export const REVIEW_REASONS = ['mixed', 'unclear', 'wrongValues'];

/**
 * Empty (null) only while the receipt needs review: the photo could not be
 * read. An amount is never stored as 0.
 */
function requiredUnlessReview() {
  return this.receiptStatus !== 'needsReview';
}

const centavos = {
  type: Number,
  default: null,
  required: requiredUnlessReview,
  min: 1,
  validate: {
    validator: (value) => value === null || Number.isSafeInteger(value),
    message: '{PATH} must be whole centavos.',
  },
};

const transactionSchema = new Schema(
  {
    reference: { type: String, required: true, match: REFERENCE_PATTERN },
    cardholderId: { type: Schema.Types.ObjectId, ref: 'Cardholder', required: true },
    establishmentId: { type: Schema.Types.ObjectId, ref: 'Establishment', required: true },
    cashierName: { type: String, required: true, trim: true, maxlength: 60 },
    cardType: { type: String, enum: ['sc', 'pwd'], required: true },
    totalCentavos: centavos,
    discountCentavos: centavos,
    discountType: {
      type: String,
      enum: [...DISCOUNT_TYPES, null],
      default: null,
      required: requiredUnlessReview,
    },
    // Vocabulary is OPEN (medicine, bnpc, food, general, ...).
    itemCategories: { type: [String], default: [] },
    receiptStatus: { type: String, enum: ['ok', 'needsReview'], required: true, default: 'ok' },
    reviewReasons: { type: [{ type: String, enum: REVIEW_REASONS }], default: [] },
    // No longer written: values cannot be typed in, and the system sets no
    // flags. Both fields stay because older transactions have them.
    cashierCorrected: { type: Boolean, default: false },
    flags: { type: [String], default: [] },
    // UUID the cashier app makes once per save and repeats on retries. A
    // repeat from the same store returns the saved transaction (see index).
    clientRequestId: { type: String, trim: true, lowercase: true, maxlength: 36 },
    // Stored only when the duplicate-receipt check is on.
    receiptNumber: { type: String, trim: true, maxlength: 64 },
    receiptImageUrl: { type: String },
    // Web Portal review. reviewedBy holds an `admins._id` (collection owned by
    // the Web Portal; no model here).
    reviewedBy: { type: Schema.Types.ObjectId },
    reviewedAt: { type: Date },
    reviewNotes: { type: String, maxlength: 1000 },
  },
  { timestamps: true, collection: 'transactions' },
);

transactionSchema.index({ reference: 1 }, { unique: true });
transactionSchema.index({ establishmentId: 1, createdAt: -1 });
transactionSchema.index({ cardholderId: 1, createdAt: -1 });
transactionSchema.index({ cardholderId: 1, discountType: 1, createdAt: -1 });
transactionSchema.index({ receiptStatus: 1, createdAt: -1 });
transactionSchema.index(
  { establishmentId: 1, receiptNumber: 1 },
  { partialFilterExpression: { receiptNumber: { $exists: true } } },
);
// No double saving. Transactions without a clientRequestId are not indexed.
transactionSchema.index(
  { establishmentId: 1, clientRequestId: 1 },
  { unique: true, partialFilterExpression: { clientRequestId: { $type: 'string' } } },
);

transactionSchema.pre('validate', function () {
  if (
    Number.isFinite(this.totalCentavos) &&
    Number.isFinite(this.discountCentavos) &&
    this.discountCentavos > this.totalCentavos
  ) {
    this.invalidate('discountCentavos', 'discountCentavos cannot be more than totalCentavos.');
  }
  // Decided once, when the transaction is made. A review can set it to `ok`.
  if (this.isNew) {
    if (this.discountType === 'mixed') this.reviewReasons.addToSet('mixed');
    if (this.reviewReasons.length > 0) this.receiptStatus = 'needsReview';
  }
});

export const Transaction = mongoose.model('Transaction', transactionSchema);
