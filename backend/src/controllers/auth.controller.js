const bcrypt = require('bcryptjs');

const User = require('../models/User');
const RefreshSession = require('../models/RefreshSession');
const tokens = require('../config/tokens');
const {
  validateRegisterPayload,
  validateLoginPayload,
  validateTokenPayload,
} = require('../validators/auth.validator');

const DUMMY_PASSWORD_HASH = bcrypt.hashSync('not-a-real-password', 12);

function validationFailed(res, errors) {
  return res.status(400).json({ error: 'Invalid request.', details: errors });
}

function serializeUser(user) {
  return {
    id: String(user._id),
    fullName: user.fullName,
    email: user.email,
    phone: user.phone || null,
    role: user.role,
    familyCircleCompleted: user.familyCircleCompleted,
  };
}

async function issueSession(user) {
  const signed = tokens.signRefreshToken(user);

  await RefreshSession.create({
    user: user._id,
    jti: signed.jti,
    tokenHash: tokens.hashToken(signed.token),
    expiresAt: signed.expiresAt,
  });

  return signed.token;
}

async function issueAuthResponse(res, user, status = 200, message) {
  const accessToken = tokens.signAccessToken(user);
  const refreshToken = await issueSession(user);

  const body = {
    user: serializeUser(user),
    accessToken,
    refreshToken,
    expiresIn: tokens.accessTtl(),
  };
  if (message) body.message = message;

  return res.status(status).json(body);
}

async function revokeAllSessions(userId) {
  await RefreshSession.updateMany(
    { user: userId, revokedAt: null },
    { $set: { revokedAt: new Date() } },
  );
}

async function register(req, res, next) {
  const { value, errors } = validateRegisterPayload(req.body);
  if (errors.length > 0) return validationFailed(res, errors);

  try {
    const existingQuery = [{ email: value.email }];
    if (value.phone) existingQuery.push({ phone: value.phone });

    const existing = await User.findOne({ $or: existingQuery });
    if (existing) {
      return res.status(409).json({
        error: 'An account with this email or phone number already exists.',
      });
    }

    const user = await User.create({
      fullName: value.fullName,
      email: value.email,
      phone: value.phone,
      password: await bcrypt.hash(value.password, 12),
      role: 'user',
    });

    return await issueAuthResponse(
      res,
      user,
      201,
      'Account created.',
    );
  } catch (error) {
    if (error.code === 11000) {
      return res.status(409).json({
        error: 'An account with this email or phone number already exists.',
      });
    }
    return next(error);
  }
}

async function login(req, res, next) {
  const { value, errors } = validateLoginPayload(req.body);
  if (errors.length > 0) return validationFailed(res, errors);

  try {
    const user = await User.findOne({ email: value.email }).select('+password');
    const passwordMatches = await bcrypt.compare(
      value.password,
      user ? user.password : DUMMY_PASSWORD_HASH,
    );

    if (!user || !passwordMatches) {
      return res.status(401).json({ error: 'Invalid email or password.' });
    }

    return await issueAuthResponse(res, user);
  } catch (error) {
    return next(error);
  }
}

async function refresh(req, res, next) {
  const { value, errors } = validateTokenPayload(req.body);
  if (errors.length > 0) return validationFailed(res, errors);

  let payload;
  try {
    payload = tokens.verifyRefreshToken(value.refreshToken);
  } catch (_) {
    return res.status(401).json({ error: 'Invalid or expired refresh token.' });
  }

  try {
    const tokenHash = tokens.hashToken(value.refreshToken);
    const session = await RefreshSession.findOne({ jti: payload.jti });

    if (!session || String(session.user) !== payload.sub) {
      return res.status(401).json({ error: 'Invalid or expired refresh token.' });
    }

    if (
      session.revokedAt ||
      session.expiresAt <= new Date() ||
      !tokens.safeTokenEqual(session.tokenHash, tokenHash)
    ) {
      await revokeAllSessions(session.user);
      return res.status(401).json({ error: 'Invalid or expired refresh token.' });
    }

    session.revokedAt = new Date();
    await session.save();

    const user = await User.findById(payload.sub);
    if (!user) {
      return res.status(401).json({ error: 'Invalid or expired refresh token.' });
    }

    return await issueAuthResponse(res, user);
  } catch (error) {
    return next(error);
  }
}

async function logout(req, res, next) {
  const { value, errors } = validateTokenPayload(req.body);
  if (errors.length > 0) return validationFailed(res, errors);

  let payload;
  try {
    payload = tokens.verifyRefreshToken(value.refreshToken, {
      ignoreExpiration: true,
    });
  } catch (_) {
    return res.json({ message: 'Logged out.' });
  }

  try {
    const session = await RefreshSession.findOne({ jti: payload.jti });
    if (
      session &&
      String(session.user) === payload.sub &&
      tokens.safeTokenEqual(
        session.tokenHash,
        tokens.hashToken(value.refreshToken),
      ) &&
      session.revokedAt === null
    ) {
      session.revokedAt = new Date();
      await session.save();
    }

    return res.json({ message: 'Logged out.' });
  } catch (error) {
    return next(error);
  }
}

async function me(req, res, next) {
  try {
    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(401).json({ error: 'Invalid access token.' });
    }
    return res.json({ user: serializeUser(user) });
  } catch (error) {
    return next(error);
  }
}

module.exports = {
  register,
  login,
  refresh,
  logout,
  me,
  serializeUser,
};
