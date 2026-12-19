// eslint-disable-next-line no-unused-vars
function errorHandler(error, req, res, next) {
  if (res.headersSent) {
    return next(error);
  }

  if (error.name === 'ValidationError') {
    const details = Object.values(error.errors).map((issue) => issue.message);
    return res.status(400).json({ error: 'Invalid request.', details });
  }

  if (error.name === 'CastError') {
    return res.status(400).json({
      error: `Invalid value for "${error.path}".`,
    });
  }

  if (error.name === 'MulterError') {
    const messages = {
      LIMIT_FILE_SIZE: 'Each image must be 10 MB or smaller.',
      LIMIT_FILE_COUNT: 'Too many images. A maximum of 10 is allowed.',
      LIMIT_UNEXPECTED_FILE: 'Unexpected file field. Use "photos".',
    };

    return res.status(400).json({
      error: messages[error.code] || 'Image upload failed.',
    });
  }

  if (error.status && error.status < 500) {
    return res.status(error.status).json({ error: error.message });
  }

  if (error.code === 11000) {
    if (error.model === 'Report') {
      return res.status(409).json({
        error: 'A report with this reportId already exists.',
      });
    }
    if (error.model === 'User') {
      return res.status(409).json({
        error: 'An account with this email or phone number already exists.',
      });
    }
    return res.status(409).json({ error: 'This record already exists.' });
  }

  console.error(error);
  return res.status(500).json({ error: 'Internal server error.' });
}

module.exports = errorHandler;
