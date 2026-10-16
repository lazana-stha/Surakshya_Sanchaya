import mongoose from "mongoose";

const emergencyReportSchema = new mongoose.Schema(
  {
    reportId: {
      type: String,
      required: true,
      unique: true,
      trim: true,
    },

    disasterType: {
      type: String,
      required: true,
      trim: true,
      enum: ["landslide", "flood", "earthquake", "fire"],
    },

    status: {
      type: String,
      required: true,
      trim: true,
      enum: ["safe", "emergency"],
    },

    name: {
      type: String,
      trim: true,
      default: "",
    },

    description: {
      type: String,
      trim: true,
      default: "",
    },

    latitude: {
      type: Number,
      default: null,
    },

    longitude: {
      type: Number,
      default: null,
    },

    createdAt: {
      type: Date,
      default: Date.now,
    },
  },
  { versionKey: false },
);

const EmergencyReport = mongoose.model("EmergencyReport", emergencyReportSchema);

export default EmergencyReport;
