const mongoose = require('mongoose');

// Field names mirror exactly what the Flutter app writes to Hive, so the same
// payload can be sent to the API without renaming anything client-side.
const reportSchema = new mongoose.Schema(
  {
    reportId: {
      type: String,
      required: true,
      unique: true,
      trim: true,
    },
    type: {
      type: String,
      required: true,
      enum: ['landslide', 'flood', 'earthquake', 'fire'],
    },
    status: {
      type: String,
      required: true,
      enum: ['safe', 'emergency'],
    },
    name: {
      type: String,
      required: true,
      trim: true,
      maxlength: 60,
    },
    description: {
      type: String,
      default: '',
      maxlength: 500,
    },
    latitude: {
      type: Number,
      default: null,
      min: -90,
      max: 90,
    },
    longitude: {
      type: Number,
      default: null,
      min: -180,
      max: 180,
    },
    photoPaths: {
      type: [String],
      default: [],
    },
    photoUrls: {
      type: [String],
      default: [],
    },
    createdAt: {
      type: Date,
      required: true,
    },
    syncStatus: {
      type: String,
      enum: ['pending', 'synced'],
      default: 'pending',
    },
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
      index: true,
    },
  },
  {
    // `createdAt` is supplied by the Flutter app (its real report time), so only
    // manage `updatedAt` automatically.
    timestamps: { createdAt: false, updatedAt: 'updatedAt' },
  },
);

reportSchema.index({ createdAt: -1 });

const Report = mongoose.model('Report', reportSchema);

module.exports = Report;
