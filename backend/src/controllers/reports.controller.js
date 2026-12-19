const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const Report = require('../models/Report');
const { uploadsDir } = require('../config/upload');
const {
  validateReportPayload,
  validateReportUpdatePayload,
} = require('../validators/report.validator');

function serialize(report) {
  return {
    _id: report._id,
    reportId: report.reportId,
    type: report.type,
    status: report.status,
    name: report.name,
    description: report.description,
    latitude: report.latitude,
    longitude: report.longitude,
    photoPaths: report.photoPaths,
    photoUrls: report.photoUrls,
    createdAt: report.createdAt,
    updatedAt: report.updatedAt,
    syncStatus: report.syncStatus,
    ...(report.userId ? { userId: String(report.userId) } : {}),
  };
}

function canModifyReport(req, res, report) {
  if (!report.userId) return true;

  if (!req.user) {
    res.status(401).json({
      error: 'Authentication is required to modify this report.',
    });
    return false;
  }

  if (String(report.userId) !== String(req.user._id)) {
    res.status(403).json({ error: 'You do not own this report.' });
    return false;
  }

  return true;
}

/**
 * Best-effort removal of image files referenced by a report. Missing files are
 * ignored so a cleanup failure never blocks the API response.
 */
async function removeUploadedFiles(references) {
  for (const reference of references) {
    const filename = path.basename(String(reference));
    if (!filename) continue;

    try {
      await fs.promises.unlink(path.join(uploadsDir, filename));
    } catch (_) {
      // Already gone or not removable; nothing else to do.
    }
  }
}

function validationFailed(res, errors) {
  return res.status(400).json({ error: 'Invalid report.', details: errors });
}

/**
 * POST /api/reports
 *
 * Creates an emergency report. A client-supplied `reportId` acts as an
 * idempotency key, so retrying the same request updates that report instead of
 * creating duplicates (this keeps the Flutter connection test's fixed ID safe).
 */
async function createReport(req, res, next) {
  const { value, errors } = validateReportPayload(req.body);

  if (errors.length > 0) {
    return validationFailed(res, errors);
  }

  if (!value.reportId) {
    value.reportId = crypto.randomUUID();
  }

  const { reportId, ...fields } = value;

  if (req.user) {
    fields.userId = req.user._id;
  }

  try {
    const existing = await Report.findOne({ reportId });
    if (existing && !canModifyReport(req, res, existing)) {
      return undefined;
    }

    const report = await Report.findOneAndUpdate(
      { reportId },
      { $set: fields, $setOnInsert: { reportId } },
      {
        new: true,
        upsert: true,
        runValidators: true,
        setDefaultsOnInsert: true,
      },
    );

    return res.status(201).json(serialize(report));
  } catch (error) {
    return next(error);
  }
}

/**
 * GET /api/reports
 * Returns every report, newest first.
 */
async function listReports(req, res, next) {
  try {
    const reports = await Report.find().sort({ createdAt: -1 });
    return res.json(reports.map(serialize));
  } catch (error) {
    return next(error);
  }
}

/**
 * GET /api/reports/:id
 * Returns one report by its MongoDB `_id`.
 */
async function getReport(req, res, next) {
  try {
    const report = await Report.findById(req.params.id);

    if (!report) {
      return res.status(404).json({ error: 'Report not found.' });
    }

    return res.json(serialize(report));
  } catch (error) {
    return next(error);
  }
}

/**
 * PUT /api/reports/:id
 * Updates the supplied fields of an existing report and returns the updated
 * document. `reportId` cannot be changed.
 */
async function updateReport(req, res, next) {
  const { value, errors } = validateReportUpdatePayload(req.body);

  if (errors.length > 0) {
    return validationFailed(res, errors);
  }

  try {
    const existing = await Report.findById(req.params.id);
    if (!existing) {
      return res.status(404).json({ error: 'Report not found.' });
    }
    if (!canModifyReport(req, res, existing)) return undefined;

    const report = await Report.findByIdAndUpdate(
      req.params.id,
      { $set: value },
      { new: true, runValidators: true },
    );

    return res.json(serialize(report));
  } catch (error) {
    return next(error);
  }
}

/**
 * POST /api/reports/:id/images
 *
 * Accepts multipart/form-data with one or more files in the `photos` field.
 * Files are written to disk and only their public URLs are stored on the
 * report document in MongoDB.
 */
async function uploadReportImages(req, res, next) {
  const files = req.files || [];

  if (files.length === 0) {
    return res.status(400).json({
      error:
        'No images uploaded. Send files in the "photos" field of a multipart/form-data request.',
    });
  }

  try {
    const report = await Report.findById(req.params.id);

    if (!report) {
      await removeUploadedFiles(files.map((file) => file.filename));
      return res.status(404).json({ error: 'Report not found.' });
    }

    if (!canModifyReport(req, res, report)) {
      await removeUploadedFiles(files.map((file) => file.filename));
      return undefined;
    }

    const photoUrls = files.map((file) => `/uploads/${file.filename}`);
    report.photoUrls.push(...photoUrls);

    try {
      await report.save();
    } catch (error) {
      await removeUploadedFiles(photoUrls);
      return next(error);
    }

    return res.status(201).json({
      message: 'Images uploaded.',
      photoUrls,
      report: serialize(report),
    });
  } catch (error) {
    await removeUploadedFiles(files.map((file) => file.filename));
    return next(error);
  }
}

/**
 * DELETE /api/reports/:id
 * Removes one report by its MongoDB `_id`, including its uploaded images.
 */
async function deleteReport(req, res, next) {
  try {
    const report = await Report.findById(req.params.id);

    if (!report) {
      return res.status(404).json({ error: 'Report not found.' });
    }
    if (!canModifyReport(req, res, report)) return undefined;

    await Report.findByIdAndDelete(req.params.id);
    await removeUploadedFiles(report.photoUrls || []);

    return res.json({
      message: 'Report deleted.',
      _id: report._id,
      reportId: report.reportId,
    });
  } catch (error) {
    return next(error);
  }
}

module.exports = {
  createReport,
  listReports,
  getReport,
  updateReport,
  uploadReportImages,
  deleteReport,
};
