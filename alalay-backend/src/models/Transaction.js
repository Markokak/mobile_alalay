import mongoose from 'mongoose';

const { Schema } = mongoose;

export const REFERENCE_PATTERN = /^ALY-\d{2}-\d{7}$/;
export const DISCOUNT_TYPES = ['twenty', 'five', 'mixed'];

const centavos = {
  type: Number,
  required: true,
  min: 0,
  validate: { validator: Number.isSafeInteger, message: '{PATH} must be whole centavos.' },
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
    discountType: { type: String, enum: DISCOUNT_TYPES, required: true },
    // Vocabulary is OPEN (medicine, bnpc, food, general, ...).
    itemCategories: { type: [String], default: [] },
    receiptStatus: { type: String, enum: ['ok', 'needsReview'], required: true, default: 'ok' },
    cashierCorrected: { type: Boolean, default: false },
    // Set by the server or the Web Portal only. Known: overBnpcWeeklyCap,
    // unusualFrequency.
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
  if (this.discountType === 'mixed') this.receiptStatus = 'needsReview';
});

export const Transaction = mongoose.model('Transaction', transactionSchema);
