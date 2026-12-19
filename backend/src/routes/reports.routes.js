const express = require('express');

const {
  createReport,
  listReports,
  getReport,
  updateReport,
  uploadReportImages,
  deleteReport,
} = require('../controllers/reports.controller');
const { upload } = require('../config/upload');
const validateObjectId = require('../middleware/validateObjectId');
const { optionalAuthenticate } = require('../middleware/authenticate');

const router = express.Router();

router.post('/', optionalAuthenticate, createReport);
router.get('/', listReports);
router.get('/:id', validateObjectId, getReport);
router.put('/:id', validateObjectId, optionalAuthenticate, updateReport);
router.post(
  '/:id/images',
  validateObjectId,
  optionalAuthenticate,
  upload.array('photos', 10),
  uploadReportImages,
);
router.delete('/:id', validateObjectId, optionalAuthenticate, deleteReport);

module.exports = router;
