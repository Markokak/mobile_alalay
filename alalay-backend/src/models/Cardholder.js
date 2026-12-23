import mongoose from 'mongoose';

import { rules } from '../config/rules.js';
import { cardTypeFromIdNumber } from '../utils/idNumber.js';
import { toBusinessDateOnly, toDateOnly } from '../utils/week.js';

const { Schema } = mongoose;

const cardholderSchema = new Schema(
  {
    idNumber: {
      type: String,
      required: true,
      trim: true,
      uppercase: true,
      match: rules.idNumberPattern,
    },
    cardType: { type: String, enum: ['sc', 'pwd'], required: true },
    displayName: { type: String, required: true, trim: true, maxlength: 120 },
    // Barangay only. Never store a full address.
    barangay: { type: String, required: true, trim: true, maxlength: 80 },
    // Date only (UTC midnight). Used only to verify a claim; never returned.
    birthdate: { type: Date, required: true, select: false },
    status: { type: String, enum: ['active', 'inactive', 'revoked'], default: 'active' },
    // Date only. The card is valid through the end of this day in
    // Asia/Manila. Missing or null = no expiry (some PWD IDs are valid for life).
    expiryDate: { type: Date },
    qrPayload: { type: String, trim: true },
    // Absent until claimed. Never set to null (see the partial index).
    userId: { type: Schema.Types.ObjectId, ref: 'User' },
    claimedAt: { type: Date },
  },
  { timestamps: true, collection: 'cardholders' },
);

cardholderSchema.index({ idNumber: 1 }, { unique: true });
cardholderSchema.index(
  { userId: 1 },
  { unique: true, partialFilterExpression: { userId: { $type: 'objectId' } } },
);
cardholderSchema.index({ barangay: 1, cardType: 1 });

cardholderSchema.pre('validate', function () {
  if (this.idNumber) {
    const expected = cardTypeFromIdNumber(this.idNumber);
    if (expected && this.cardType && this.cardType !== expected) {
      this.invalidate('cardType', 'cardType must match the ID number prefix.');
    }
    if (!this.qrPayload) this.qrPayload = this.idNumber;
  }
  if (this.birthdate instanceof Date && !Number.isNaN(this.birthdate.getTime())) {
    this.birthdate = toDateOnly(this.birthdate);
  }
  // Stored as UTC midnight of its Manila calendar date.
  if (this.expiryDate instanceof Date && !Number.isNaN(this.expiryDate.getTime())) {
    this.expiryDate = toBusinessDateOnly(this.expiryDate);
  }
});

export const Cardholder = mongoose.model('Cardholder', cardholderSchema);
