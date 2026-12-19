const crypto = require('crypto');
const jwt = require('jsonwebtoken');

function readSecret(name) {
  const value = process.env[name];
  if (!value || value.length < 32) {
    throw new Error(
      `${name} must be set to a secret of at least 32 characters.`,
    );
  }
  return value;
}

function accessSecret() {
  return readSecret('JWT_ACCESS_SECRET');
}

function refreshSecret() {
  return readSecret('JWT_REFRESH_SECRET');
}

function accessTtl() {
  return process.env.ACCESS_TOKEN_TTL || '15m';
}

function refreshTtl() {
  return process.env.REFRESH_TOKEN_TTL || '7d';
}

function signAccessToken(user) {
  return jwt.sign(
    { sub: String(user._id), role: user.role, type: 'access' },
    accessSecret(),
    { algorithm: 'HS256', expiresIn: accessTtl() },
  );
}

function signRefreshToken(user) {
  const jti = crypto.randomUUID();
  const token = jwt.sign(
    { sub: String(user._id), jti, type: 'refresh' },
    refreshSecret(),
    { algorithm: 'HS256', expiresIn: refreshTtl() },
  );
  const decoded = jwt.decode(token);

  return {
    token,
    jti,
    expiresAt: new Date(decoded.exp * 1000),
  };
}

function verifyAccessToken(token) {
  const payload = jwt.verify(token, accessSecret(), { algorithms: ['HS256'] });
  if (payload.type !== 'access' || !payload.sub) {
    throw new jwt.JsonWebTokenError('Unexpected token type.');
  }
  return payload;
}

function verifyRefreshToken(token, options = {}) {
  const payload = jwt.verify(token, refreshSecret(), {
    algorithms: ['HS256'],
    ...options,
  });
  if (payload.type !== 'refresh' || !payload.sub || !payload.jti) {
    throw new jwt.JsonWebTokenError('Unexpected token type.');
  }
  return payload;
}

function hashToken(token) {
  return crypto.createHash('sha256').update(token).digest('hex');
}

function safeTokenEqual(firstHash, secondHash) {
  const first = Buffer.from(String(firstHash));
  const second = Buffer.from(String(secondHash));
  if (first.length !== second.length) return false;
  return crypto.timingSafeEqual(first, second);
}

function generateInvitationCode() {
  return crypto.randomBytes(24).toString('base64url');
}

function hashInvitationCode(code) {
  return hashToken(code);
}

module.exports = {
  signAccessToken,
  signRefreshToken,
  verifyAccessToken,
  verifyRefreshToken,
  hashToken,
  safeTokenEqual,
  generateInvitationCode,
  hashInvitationCode,
  accessTtl,
  refreshTtl,
};
