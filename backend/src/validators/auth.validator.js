const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function isPlainObject(value) {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function normalizeEmail(value) {
  if (typeof value !== 'string') return null;
  const email = value.trim().toLowerCase();
  if (email.length === 0 || email.length > 254 || !EMAIL_PATTERN.test(email)) {
    return null;
  }
  return email;
}

function normalizePhone(value) {
  if (typeof value !== 'string') return null;
  const compact = value.trim().replace(/[\s\-().]/g, '');
  if (!/^\+?\d{7,15}$/.test(compact)) return null;
  return compact;
}

function validateRegisterPayload(body) {
  if (!isPlainObject(body)) {
    return { value: null, errors: ['Request body must be a JSON object.'] };
  }

  const errors = [];
  const value = {};

  if (
    typeof body.fullName !== 'string' ||
    body.fullName.trim().length < 2 ||
    body.fullName.trim().length > 100
  ) {
    errors.push('"fullName" must be between 2 and 100 characters.');
  } else {
    value.fullName = body.fullName.trim();
  }

  const email = normalizeEmail(body.email);
  if (!email) {
    errors.push('"email" must be a valid email address.');
  } else {
    value.email = email;
  }

  if (
    typeof body.password !== 'string' ||
    body.password.length < 8 ||
    body.password.length > 128
  ) {
    errors.push('"password" must be between 8 and 128 characters.');
  } else if (body.password !== body.confirmPassword) {
    errors.push('"confirmPassword" must match "password".');
  } else {
    value.password = body.password;
  }

  if (Object.prototype.hasOwnProperty.call(body, 'role')) {
    errors.push('"role" cannot be supplied during registration.');
  }

  if (
    body.phone !== undefined &&
    body.phone !== null &&
    body.phone !== ''
  ) {
    const phone = normalizePhone(body.phone);
    if (!phone) {
      errors.push('"phone" must be a valid phone number.');
    } else {
      value.phone = phone;
    }
  }

  return { value: errors.length === 0 ? value : null, errors };
}

function validateLoginPayload(body) {
  if (!isPlainObject(body)) {
    return { value: null, errors: ['Request body must be a JSON object.'] };
  }

  const errors = [];
  const email = normalizeEmail(body.email);
  if (!email) errors.push('"email" must be a valid email address.');

  if (typeof body.password !== 'string' || body.password.length === 0) {
    errors.push('"password" is required.');
  }

  if (errors.length > 0) {
    return { value: null, errors };
  }

  return { value: { email, password: body.password }, errors: [] };
}

function validateTokenPayload(body) {
  if (!isPlainObject(body)) {
    return { value: null, errors: ['Request body must be a JSON object.'] };
  }

  if (typeof body.refreshToken !== 'string' || body.refreshToken.length === 0) {
    return {
      value: null,
      errors: ['"refreshToken" is required.'],
    };
  }

  return { value: { refreshToken: body.refreshToken }, errors: [] };
}

function validateInvitationTarget(body) {
  if (!isPlainObject(body)) {
    return { value: null, errors: ['Request body must be a JSON object.'] };
  }

  const hasEmail =
    Object.prototype.hasOwnProperty.call(body, 'email') &&
    body.email !== undefined &&
    body.email !== null &&
    body.email !== '';
  const hasPhone =
    Object.prototype.hasOwnProperty.call(body, 'phone') &&
    body.phone !== undefined &&
    body.phone !== null &&
    body.phone !== '';

  if (hasEmail === hasPhone) {
    return {
      value: null,
      errors: ['Supply exactly one of "email" or "phone".'],
    };
  }

  if (hasEmail) {
    const email = normalizeEmail(body.email);
    if (!email) {
      return { value: null, errors: ['"email" must be a valid email address.'] };
    }
    return { value: { email }, errors: [] };
  }

  const phone = normalizePhone(body.phone);
  if (!phone) {
    return { value: null, errors: ['"phone" must be a valid phone number.'] };
  }
  return { value: { phone }, errors: [] };
}

function validateInvitationCode(body) {
  if (!isPlainObject(body)) {
    return { value: null, errors: ['Request body must be a JSON object.'] };
  }

  if (
    typeof body.code !== 'string' ||
    body.code.trim().length < 16 ||
    body.code.trim().length > 200
  ) {
    return { value: null, errors: ['"code" must be a valid invitation code.'] };
  }

  return { value: { code: body.code.trim() }, errors: [] };
}

module.exports = {
  isPlainObject,
  normalizeEmail,
  normalizePhone,
  validateRegisterPayload,
  validateLoginPayload,
  validateTokenPayload,
  validateInvitationTarget,
  validateInvitationCode,
};
