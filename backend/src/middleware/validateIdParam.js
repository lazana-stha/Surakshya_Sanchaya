const mongoose = require('mongoose');

function validateIdParam(param = 'id', label = 'id') {
  return function validateId(req, res, next) {
    if (!mongoose.isValidObjectId(req.params[param])) {
      return res.status(400).json({ error: `Invalid ${label}.` });
    }
    return next();
  };
}

module.exports = validateIdParam;
