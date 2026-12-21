import mongoose from 'mongoose';

const { Schema } = mongoose;

// Written by the Web Portal; read by the Beneficiary App.
const announcementSchema = new Schema(
  {
    title: { type: String, required: true, trim: true, maxlength: 150 },
    body: { type: String, required: true, trim: true, maxlength: 5000 },
    targetCardType: { type: String, enum: ['all', 'sc', 'pwd'], default: 'all' },
    // null or missing = every barangay.
    barangay: { type: String, trim: true, maxlength: 80, default: null },
    source: { type: String, enum: ['lgu', 'osca', 'pdao'] },
  },
  { timestamps: true, collection: 'announcements' },
);

announcementSchema.index({ createdAt: -1 });
announcementSchema.index({ targetCardType: 1, barangay: 1, createdAt: -1 });

export const Announcement = mongoose.model('Announcement', announcementSchema);
