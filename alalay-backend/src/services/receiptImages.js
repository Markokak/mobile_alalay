import { Readable } from 'node:stream';
import { pipeline } from 'node:stream/promises';

import mongoose from 'mongoose';

const BUCKET_NAME = 'receiptImages';

function bucket() {
  return new mongoose.mongo.GridFSBucket(mongoose.connection.db, { bucketName: BUCKET_NAME });
}

/** Checks the file signature, not only the declared type. */
export function detectImageType(buffer) {
  if (buffer.length >= 3 && buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) {
    return 'image/jpeg';
  }
  const png = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  if (buffer.length >= png.length && png.every((b, i) => buffer[i] === b)) {
    return 'image/png';
  }
  return null;
}

/**
 * Stores the photo under the transaction reference, replacing any earlier
 * upload. The new file is written before old ones are removed.
 */
export async function saveReceiptImage(reference, buffer, contentType) {
  const files = bucket();
  const upload = files.openUploadStream(reference, { metadata: { contentType } });
  await pipeline(Readable.from([buffer]), upload);

  const older = await files.find({ filename: reference, _id: { $ne: upload.id } }).toArray();
  for (const file of older) {
    await files.delete(file._id);
  }
  return upload.id;
}

/** Latest photo for a reference, or null. */
export async function openReceiptImage(reference) {
  const files = bucket();
  const [file] = await files
    .find({ filename: reference })
    .sort({ uploadDate: -1 })
    .limit(1)
    .toArray();
  if (!file) return null;
  return {
    stream: files.openDownloadStream(file._id),
    contentType: file.metadata?.contentType ?? 'application/octet-stream',
    length: file.length,
  };
}
