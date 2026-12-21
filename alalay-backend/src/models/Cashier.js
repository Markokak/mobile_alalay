import mongoose from 'mongoose';

const { Schema } = mongoose;

/** Trims and collapses inner whitespace. */
export function cleanCashierName(name) {
  return String(name ?? '')
    .trim()
    .replace(/\s+/g, ' ');
}

/** Case-insensitive key used for the duplicate check. */
export function cashierNameKey(name) {
  return cleanCashierName(name).toLowerCase();
}

const cashierSchema = new Schema(
  {
    establishmentId: { type: Schema.Types.ObjectId, ref: 'Establishment', required: true },
    name: {
      type: String,
      required: true,
      minlength: 1,
      maxlength: 60,
      set: cleanCashierName,
    },
    nameKey: { type: String, required: true },
    // "Delete" is a soft delete so transaction history keeps the name.
    active: { type: Boolean, default: true },
  },
  { timestamps: true, collection: 'cashiers' },
);

cashierSchema.index(
  { establishmentId: 1, nameKey: 1 },
  { unique: true, partialFilterExpression: { active: true } },
);

cashierSchema.pre('validate', function () {
  this.nameKey = cashierNameKey(this.name);
});

export const Cashier = mongoose.model('Cashier', cashierSchema);
