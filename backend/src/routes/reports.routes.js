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

const router = express.Router();

router.post('/', createReport);
router.get('/', listReports);
router.get('/:id', validateObjectId, getReport);
router.put('/:id', validateObjectId, updateReport);
router.post(
  '/:id/images',
  validateObjectId,
  upload.array('photos', 10),
  uploadReportImages,
);
router.delete('/:id', validateObjectId, deleteReport);

module.exports = router;
