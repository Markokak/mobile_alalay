import mongoose from 'mongoose';

const { Schema } = mongoose;

export const MAX_FCM_TOKENS = 5;

const userSchema = new Schema(
  {
    cardholderId: { type: Schema.Types.ObjectId, ref: 'Cardholder', required: true },
    // Accounts belong to cardholders only (no companion or caregiver accounts).
    role: { type: String, enum: ['cardholder'], default: 'cardholder' },
    passwordHash: { type: String, required: true, select: false },
    status: { type: String, enum: ['active', 'disabled'], default: 'active' },
    consentAt: { type: Date, required: true },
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
