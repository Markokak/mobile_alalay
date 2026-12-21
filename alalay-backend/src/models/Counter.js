import mongoose from 'mongoose';

const { Schema } = mongoose;

// One document per Manila year, e.g. { _id: 'txn-26', seq: 42 }.
const counterSchema = new Schema(
  {
    _id: { type: String, required: true },
    seq: { type: Number, required: true, default: 0 },
  },
  { timestamps: true, collection: 'counters', versionKey: false },
);

export const Counter = mongoose.model('Counter', counterSchema);
