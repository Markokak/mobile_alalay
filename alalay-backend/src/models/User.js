import mongoose from 'mongoose';

const { Schema } = mongoose;

export const MAX_FCM_TOKENS = 5;

const userSchema = new Schema(
  {
    cardholderId: { type: Schema.Types.ObjectId, ref: 'Cardholder', required: true },
    // Accounts belong to cardholders only (no companion or caregiver accounts).
    role: { type: String, enum: ['cardholder'], default: 'cardholder' },
    // From the earlier password login. Kept, but no longer written or read.
    passwordHash: { type: String, select: false },
    // `disabled`: the office deactivated the account.
    status: { type: String, enum: ['active', 'disabled'], default: 'active' },
    // When the privacy notice was accepted, set at every activation.
    consentAt: { type: Date, required: true },
    pinHash: { type: String, select: false },
    // Last time the right PIN was entered. Asked again after 7 days.
    pinVerifiedAt: { type: Date },
    failedPinAttempts: { type: Number, default: 0, min: 0 },
    pinLockedUntil: { type: Date },
    // The phone that is signed in: new at every activation, and part of that
    // phone's token, so the phone before it is signed out.
    sessionId: { type: String, select: false },
    fcmTokens: {
      type: [String],
      default: [],
      validate: {
        validator: (tokens) => tokens.length <= MAX_FCM_TOKENS,
        message: `At most ${MAX_FCM_TOKENS} device tokens.`,
      },
    },
    lastLoginAt: { type: Date },
  },
  { timestamps: true, collection: 'users' },
);

userSchema.index({ cardholderId: 1, role: 1 }, { unique: true });

export const User = mongoose.model('User', userSchema);
