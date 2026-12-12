const mongoose = require('mongoose');

function validateObjectId(req, res, next) {
  if (!mongoose.isValidObjectId(req.params.id)) {
    return res.status(400).json({ error: 'Invalid report id.' });
  }

  return next();
}

module.exports = validateObjectId;
