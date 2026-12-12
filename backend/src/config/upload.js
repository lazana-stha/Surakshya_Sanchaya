const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const multer = require('multer');

// Uploaded image files live on disk; MongoDB only stores their public URLs.
const uploadsDir = path.join(__dirname, '..', '..', 'uploads');
fs.mkdirSync(uploadsDir, { recursive: true });

const allowedMimeTypes = ['image/jpeg', 'image/png', 'image/webp'];

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadsDir),
  filename: (req, file, cb) => {
    const extension = path.extname(file.originalname).toLowerCase();
    const safeExtension = ['.jpg', '.jpeg', '.png', '.webp'].includes(extension)
      ? extension
      : '.jpg';
    cb(null, `${Date.now()}-${crypto.randomUUID()}${safeExtension}`);
  },
});

function fileFilter(req, file, cb) {
  if (allowedMimeTypes.includes(file.mimetype)) {
    return cb(null, true);
  }

  const error = new Error('Only JPEG, PNG or WebP images are allowed.');
  error.status = 400;
  return cb(error);
}

const upload = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: 10 * 1024 * 1024,
    files: 10,
  },
});

module.exports = { upload, uploadsDir };
