const DISASTER_TYPES = ['landslide', 'flood', 'earthquake', 'fire'];
const STATUSES = ['safe', 'emergency'];
const SYNC_STATUSES = ['pending', 'synced'];

const UPDATE_FIELDS = [
  'type',
  'status',
  'name',
  'description',
  'latitude',
  'longitude',
  'photoPaths',
  'createdAt',
  'syncStatus',
];

function isPlainObject(value) {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function isFiniteNumber(value) {
  return typeof value === 'number' && Number.isFinite(value);
}

function validateType(value, out, errors, required) {
  if (value === undefined) {
    if (required) errors.push('"type" is required.');
    return;
  }
  if (typeof value !== 'string' || !DISASTER_TYPES.includes(value)) {
    errors.push(`"type" must be one of: ${DISASTER_TYPES.join(', ')}.`);
    return;
  }
  out.type = value;
}

function validateStatus(value, out, errors, required) {
  if (value === undefined) {
    if (required) errors.push('"status" is required.');
    return;
  }
  if (typeof value !== 'string' || !STATUSES.includes(value)) {
    errors.push(`"status" must be one of: ${STATUSES.join(', ')}.`);
    return;
  }
  out.status = value;
}

function validateName(value, out, errors, required) {
  if (value === undefined) {
    if (required) errors.push('"name" is required.');
    return;
  }
  if (typeof value !== 'string' || value.trim().length === 0) {
    errors.push('"name" is required.');
    return;
  }
  if (value.trim().length > 60) {
    errors.push('"name" must be 60 characters or fewer.');
    return;
  }
  out.name = value.trim();
}

function validateDescription(value, out, errors, defaultEmpty) {
  if (value === undefined) {
    if (defaultEmpty) out.description = '';
    return;
  }
  if (value === null) {
    out.description = '';
    return;
  }
  if (typeof value !== 'string') {
    errors.push('"description" must be a string.');
    return;
  }
  if (value.length > 500) {
    errors.push('"description" must be 500 characters or fewer.');
    return;
  }
  out.description = value;
}

function validateCoordinate(key, value, min, max, out, errors, defaultNull) {
  if (value === undefined) {
    if (defaultNull) out[key] = null;
    return;
  }
  if (value === null) {
    out[key] = null;
    return;
  }
  if (!isFiniteNumber(value) || value < min || value > max) {
    errors.push(`"${key}" must be a number between ${min} and ${max}.`);
    return;
  }
  out[key] = value;
}

function validatePhotoPaths(value, out, errors, defaultEmpty) {
  if (value === undefined) {
    if (defaultEmpty) out.photoPaths = [];
    return;
  }
  if (value === null) {
    out.photoPaths = [];
    return;
  }
  if (!Array.isArray(value) || !value.every((id) => typeof id === 'string')) {
    errors.push('"photoPaths" must be an array of strings.');
    return;
  }
  out.photoPaths = value;
}

function validateCreatedAt(value, out, errors, required) {
  if (value === undefined) {
    if (required) errors.push('"createdAt" is required.');
    return;
  }
  const createdAt = new Date(value);
  if (value === null || Number.isNaN(createdAt.getTime())) {
    errors.push('"createdAt" must be a valid ISO-8601 date.');
    return;
  }
  out.createdAt = createdAt;
}

function validateSyncStatus(value, out, errors, defaultPending) {
  if (value === undefined) {
    if (defaultPending) out.syncStatus = 'pending';
    return;
  }
  if (value === null) {
    out.syncStatus = 'pending';
    return;
  }
  if (
    typeof value !== 'string' ||
    !SYNC_STATUSES.includes(value)
  ) {
    errors.push(`"syncStatus" must be one of: ${SYNC_STATUSES.join(', ')}.`);
    return;
  }
  out.syncStatus = value;
}

function validateReportId(value, out, errors) {
  if (value === undefined || value === null) return;
  if (typeof value !== 'string' || value.trim().length === 0) {
    errors.push('"reportId" must be a non-empty string when provided.');
    return;
  }
  out.reportId = value.trim();
}

/**
 * Validates and normalises a full report payload used by POST /api/reports.
 *
 * Returns `{ value, errors }`. When `errors` is empty, `value` is safe to store.
 */
function validateReportPayload(body) {
  if (!isPlainObject(body)) {
    return { value: null, errors: ['Request body must be a JSON object.'] };
  }

  const errors = [];
  const value = {};

  validateType(body.type, value, errors, true);
  validateStatus(body.status, value, errors, true);
  validateName(body.name, value, errors, true);
  validateDescription(body.description, value, errors, true);
  validateCoordinate('latitude', body.latitude, -90, 90, value, errors, true);
  validateCoordinate(
    'longitude',
    body.longitude,
    -180,
    180,
    value,
    errors,
    true,
  );
  validatePhotoPaths(body.photoPaths, value, errors, true);
  validateCreatedAt(body.createdAt, value, errors, true);
  validateSyncStatus(body.syncStatus, value, errors, true);
  validateReportId(body.reportId, value, errors);

  return { value: errors.length === 0 ? value : null, errors };
}

/**
 * Validates a partial report payload used by PUT /api/reports/:id.
 *
 * Only the fields present in the body are validated and returned. `reportId`
 * is immutable and is rejected when supplied.
 */
function validateReportUpdatePayload(body) {
  if (!isPlainObject(body)) {
    return { value: null, errors: ['Request body must be a JSON object.'] };
  }

  const errors = [];
  const value = {};

  if (Object.prototype.hasOwnProperty.call(body, 'reportId')) {
    errors.push('"reportId" cannot be updated.');
  }

  validateType(body.type, value, errors, false);
  validateStatus(body.status, value, errors, false);
  validateName(body.name, value, errors, false);
  validateDescription(body.description, value, errors, false);
  validateCoordinate('latitude', body.latitude, -90, 90, value, errors, false);
  validateCoordinate(
    'longitude',
    body.longitude,
    -180,
    180,
    value,
    errors,
    false,
  );
  validatePhotoPaths(body.photoPaths, value, errors, false);
  validateCreatedAt(body.createdAt, value, errors, false);
  validateSyncStatus(body.syncStatus, value, errors, false);

  const providedFields = UPDATE_FIELDS.filter((field) =>
    Object.prototype.hasOwnProperty.call(body, field),
  );

  if (providedFields.length === 0 && errors.length === 0) {
    errors.push('No fields to update.');
  }

  return { value: errors.length === 0 ? value : null, errors };
}

module.exports = {
  validateReportPayload,
  validateReportUpdatePayload,
  DISASTER_TYPES,
  STATUSES,
  SYNC_STATUSES,
};
