import { randomUUID } from "node:crypto";
import { Router } from "express";

import EmergencyReport from "../models/EmergencyReport.js";

const router = Router();

// The app stores its own enum names in Hive. Older records may still hold the
// Nepali labels, so translate those here instead of silently rewriting the
// data the Flutter app sends.
const LEGACY_DISASTER_TYPES = {
  "पहिरो": "landslide",
  "बाढी": "flood",
  "भूकम्प": "earthquake",
  "आगलागी": "fire",
};

const LEGACY_STATUSES = {
  "सुरक्षित": "safe",
  "आपत्कालीन सहायता चाहिन्छ": "emergency",
};

// Hive stores the disaster as `type`; the database calls it `disasterType`.
// This is the one place that translation happens.
function normalizeReport(body = {}) {
  const rawType = body.disasterType ?? body.type;
  const rawStatus = body.status;

  return {
    reportId: body.reportId || randomUUID(),
    disasterType: LEGACY_DISASTER_TYPES[rawType] ?? rawType,
    status: LEGACY_STATUSES[rawStatus] ?? rawStatus,
    name: body.name ?? "",
    description: body.description ?? "",
    latitude: body.latitude ?? null,
    longitude: body.longitude ?? null,
    createdAt: body.createdAt ?? new Date().toISOString(),
  };
}

// POST /api/reports -> save one report (idempotent by reportId)
router.post("/", async (req, res) => {
  const report = normalizeReport(req.body);

  try {
    // Validate the whole document first: `runValidators` on an update only
    // checks the fields being set, so a missing required field would slip
    // through if we relied on the upsert alone.
    const draft = new EmergencyReport(report);
    await draft.validate();

    const { _id, createdAt, ...fields } = draft.toObject();

    const saved = await EmergencyReport.findOneAndUpdate(
      { reportId: report.reportId },
      { $set: fields, $setOnInsert: { createdAt } },
      {
        new: true,
        upsert: true,
        runValidators: true,
        setDefaultsOnInsert: true,
      },
    );

    res.status(201).json(saved);
  } catch (error) {
    if (error.name === "ValidationError") {
      return res.status(400).json({
        error: "Report validation failed.",
        details: Object.values(error.errors).map((issue) => issue.message),
      });
    }

    if (error.code === 11000) {
      return res
        .status(409)
        .json({ error: "A report with this reportId already exists." });
    }

    console.error("Failed to save report:", error);
    res.status(500).json({ error: "Failed to save the report." });
  }
});

// GET /api/reports -> all reports, newest first
router.get("/", async (req, res) => {
  try {
    const reports = await EmergencyReport.find().sort({ createdAt: -1 });

    res.status(200).json(reports);
  } catch (error) {
    console.error("Failed to load reports:", error);
    res.status(500).json({ error: "Failed to load reports." });
  }
});

export default router;
