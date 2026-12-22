import mongoose from 'mongoose';

const { Schema } = mongoose;

export const BUSINESS_TYPES = ['pharmacy', 'grocery', 'restaurant', 'other'];

const establishmentSchema = new Schema(
  {
    name: { type: String, required: true, trim: true, maxlength: 120 },
    branch: { type: String, required: true, trim: true, maxlength: 120 },
    branchCode: { type: String, required: true, trim: true, uppercase: true, maxlength: 40 },
    businessType: { type: String, enum: BUSINESS_TYPES, required: true },
    username: { type: String, required: true, trim: true, lowercase: true, maxlength: 100 },
    passwordHash: { type: String, required: true, select: false },
    // bcrypt of the 4-6 digit PIN that guards cashier-list edits.
    pinHash: { type: String, required: true, select: false },
    status: { type: String, enum: ['active', 'suspended'], default: 'active' },
    failedPinAttempts: { type: Number, default: 0, min: 0 },
    pinLockedUntil: { type: Date },
    lastLoginAt: { type: Date },
  },
  { timestamps: true, collection: 'establishments' },
);

establishmentSchema.index({ username: 1 }, { unique: true });
establishmentSchema.index({ branchCode: 1 }, { unique: true });

export const Establishment = mongoose.model('Establishment', establishmentSchema);
