const mongoose = require('mongoose');

const FamilyCircle = require('../models/FamilyCircle');
const Invitation = require('../models/Invitation');
const User = require('../models/User');
const tokens = require('../config/tokens');
const { withConsistency } = require('../config/db');
const {
  validateInvitationTarget,
  validateInvitationCode,
} = require('../validators/auth.validator');

const INVITATION_TTL_DAYS =
  Number(process.env.INVITATION_TTL_DAYS) || 7;

function validationFailed(res, errors) {
  return res.status(400).json({ error: 'Invalid request.', details: errors });
}

function sessionQuery(query, session) {
  return session ? query.session(session) : query;
}

function saveWithSession(document, session) {
  return document.save(session ? { session } : {});
}

function objectId(value) {
  return new mongoose.Types.ObjectId(String(value));
}

function serializeInvitation(invitation) {
  return {
    id: String(invitation._id),
    inviterId: String(invitation.inviter),
    inviteeUserId: invitation.inviteeUser ? String(invitation.inviteeUser) : null,
    inviteeEmail: invitation.inviteeEmail || null,
    inviteePhone: invitation.inviteePhone || null,
    status: invitation.status,
    expiresAt: invitation.expiresAt,
    createdAt: invitation.createdAt,
    respondedAt: invitation.respondedAt || null,
  };
}

function serializeCircle(circle, completed) {
  const members = (circle ? circle.members : [])
    .filter((member) => member.user)
    .map((member) => ({
      userId: String(member.user._id || member.user),
      fullName: member.user.fullName || null,
      email: member.user.email || null,
      phone: member.user.phone || null,
      addedAt: member.addedAt,
    }));

  return {
    ownerId: circle ? String(circle.owner) : null,
    members,
    count: members.length,
    familyCircleCompleted: Boolean(completed),
  };
}

function circleHasMember(circle, userId) {
  return Boolean(
    circle &&
      circle.members.some(
        (member) => String(member.user) === String(userId),
      ),
  );
}

async function ensureCircle(ownerId, session) {
  const query = sessionQuery(
    FamilyCircle.findOneAndUpdate(
      { owner: ownerId },
      { $setOnInsert: { owner: ownerId, members: [] } },
      { new: true, upsert: true },
    ),
    session,
  );

  try {
    return await query;
  } catch (error) {
    if (error.code !== 11000) throw error;
    return sessionQuery(FamilyCircle.findOne({ owner: ownerId }), session);
  }
}

async function addMemberToCircle(ownerId, memberId, addedAt, session) {
  await ensureCircle(ownerId, session);

  const member = objectId(memberId);
  const query = sessionQuery(
    FamilyCircle.updateOne(
      { owner: ownerId },
      [
        {
          $set: {
            members: {
              $concatArrays: [
                {
                  $filter: {
                    input: { $ifNull: ['$members', []] },
                    as: 'existing',
                    cond: { $ne: ['$$existing.user', member] },
                  },
                },
                [{ user: member, addedAt }],
              ],
            },
            updatedAt: addedAt,
          },
        },
      ],
    ),
    session,
  );

  return query;
}

async function removeMemberFromCircle(ownerId, memberId, session) {
  const member = objectId(memberId);
  const query = sessionQuery(
    FamilyCircle.updateOne(
      { owner: ownerId },
      [
        {
          $set: {
            members: {
              $filter: {
                input: { $ifNull: ['$members', []] },
                as: 'existing',
                cond: { $ne: ['$$existing.user', member] },
              },
            },
            updatedAt: new Date(),
          },
        },
      ],
    ),
    session,
  );

  return query;
}

async function syncCompletionStatus(ownerId, session) {
  const circle = await sessionQuery(
    FamilyCircle.findOne({ owner: ownerId }),
    session,
  );
  const completed = Boolean(circle && circle.members.length > 0);

  await sessionQuery(
    User.findByIdAndUpdate(ownerId, {
      $set: { familyCircleCompleted: completed },
    }),
    session,
  );

  return completed;
}

async function findInvitation(identifier, res) {
  if (mongoose.isValidObjectId(identifier)) {
    const invitation = await Invitation.findById(identifier);
    if (!invitation) {
      res.status(404).json({ error: 'Invitation not found.' });
      return null;
    }
    return invitation;
  }

  const invitation = await Invitation.findOne({
    codeHash: tokens.hashInvitationCode(identifier),
  });
  if (!invitation) {
    res.status(404).json({ error: 'Invitation not found.' });
    return null;
  }
  return invitation;
}

function isInvitee(invitation, user) {
  if (invitation.inviteeUser) {
    return String(invitation.inviteeUser) === String(user._id);
  }
  if (invitation.inviteeEmail && invitation.inviteeEmail === user.email) {
    return true;
  }
  if (invitation.inviteePhone && invitation.inviteePhone === user.phone) {
    return true;
  }
  return false;
}

async function sendInvitation(req, res, next) {
  const { value, errors } = validateInvitationTarget(req.body);
  if (errors.length > 0) return validationFailed(res, errors);

  try {
    const inviterId = req.user._id;
    const inviter = await User.findById(inviterId);
    if (!inviter) {
      return res.status(401).json({ error: 'Invalid access token.' });
    }

    const targetQuery = value.email ? { email: value.email } : { phone: value.phone };
    const targetUser = await User.findOne(targetQuery);

    if (targetUser && String(targetUser._id) === String(inviterId)) {
      return res.status(400).json({ error: 'You cannot invite yourself.' });
    }

    if (targetUser) {
      const [inviterCircle, targetCircle] = await Promise.all([
        FamilyCircle.findOne({ owner: inviterId }),
        FamilyCircle.findOne({ owner: targetUser._id }),
      ]);

      if (
        circleHasMember(inviterCircle, targetUser._id) ||
        circleHasMember(targetCircle, inviterId)
      ) {
        return res.status(409).json({
          error: 'You already have a Family Circle relationship with this user.',
        });
      }
    }

    const duplicateOr = [];
    if (value.email) duplicateOr.push({ inviteeEmail: value.email });
    if (value.phone) duplicateOr.push({ inviteePhone: value.phone });
    if (targetUser) duplicateOr.push({ inviteeUser: targetUser._id });

    const duplicateConditions = [
      { inviter: inviterId, status: 'pending', $or: duplicateOr },
    ];

    if (targetUser) {
      const reverseOr = [{ inviteeUser: inviterId }];
      if (inviter.email) reverseOr.push({ inviteeEmail: inviter.email });
      if (inviter.phone) reverseOr.push({ inviteePhone: inviter.phone });
      duplicateConditions.push({
        inviter: targetUser._id,
        status: 'pending',
        $or: reverseOr,
      });
    }

    const duplicate = await Invitation.findOne({ $or: duplicateConditions });
    if (duplicate) {
      return res.status(409).json({ error: 'A pending invitation already exists.' });
    }

    const code = tokens.generateInvitationCode();
    const invitation = await Invitation.create({
      inviter: inviterId,
      inviteeUser: targetUser ? targetUser._id : null,
      inviteeEmail: targetUser ? targetUser.email : value.email,
      inviteePhone: targetUser ? targetUser.phone : value.phone,
      codeHash: tokens.hashInvitationCode(code),
      expiresAt: new Date(Date.now() + INVITATION_TTL_DAYS * 24 * 60 * 60 * 1000),
    });

    const body = {
      message: targetUser
        ? 'Invitation sent.'
        : 'Invitation created. Share the code with the recipient.',
      invitation: serializeInvitation(invitation),
    };
    if (!targetUser) body.code = code;

    return res.status(201).json(body);
  } catch (error) {
    if (error.code === 11000) {
      return res.status(409).json({ error: 'A pending invitation already exists.' });
    }
    return next(error);
  }
}

async function respondToInvitation(req, res, next, action) {
  try {
    const identifier = req.params.id || (req.body && req.body.code);
    const invitation = await findInvitation(identifier, res);
    if (!invitation) return undefined;

    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(401).json({ error: 'Invalid access token.' });
    }

    if (String(invitation.inviter) === String(user._id)) {
      return res.status(400).json({ error: 'You cannot respond to your own invitation.' });
    }

    if (!isInvitee(invitation, user)) {
      return res.status(403).json({ error: 'This invitation is not for you.' });
    }

    const result = await withConsistency(async (session) => {
      const current = await sessionQuery(
        Invitation.findOne({ _id: invitation._id }),
        session,
      );

      if (!current) {
        return { error: { status: 404, message: 'Invitation not found.' } };
      }
      if (String(current.inviter) === String(user._id)) {
        return {
          error: { status: 400, message: 'You cannot respond to your own invitation.' },
        };
      }
      if (!isInvitee(current, user)) {
        return { error: { status: 403, message: 'This invitation is not for you.' } };
      }
      if (current.status !== 'pending') {
        return {
          error: { status: 409, message: 'This invitation has already been answered.' },
        };
      }
      if (current.expiresAt <= new Date()) {
        current.status = 'expired';
        current.respondedAt = new Date();
        await saveWithSession(current, session);
        return { error: { status: 410, message: 'This invitation has expired.' } };
      }

      current.inviteeUser = user._id;
      current.respondedAt = new Date();

      if (action === 'reject') {
        current.status = 'rejected';
        await saveWithSession(current, session);
        return { rejected: true, invitation: current };
      }

      const addedAt = new Date();
      try {
        await addMemberToCircle(current.inviter, user._id, addedAt, session);
        await addMemberToCircle(user._id, current.inviter, addedAt, session);
      } catch (error) {
        if (!session) {
          try {
            await removeMemberFromCircle(current.inviter, user._id);
            await syncCompletionStatus(current.inviter);
          } catch (_) {
            // Best-effort compensation when transactions are unavailable.
          }
        }
        throw error;
      }

      current.status = 'accepted';
      await saveWithSession(current, session);

      const inviterCompleted = await syncCompletionStatus(current.inviter, session);
      const recipientCompleted = await syncCompletionStatus(user._id, session);

      return {
        rejected: false,
        invitation: current,
        inviterCompleted,
        recipientCompleted,
      };
    });

    if (result.error) {
      return res.status(result.error.status).json({ error: result.error.message });
    }

    if (result.rejected) {
      return res.json({
        message: 'Invitation rejected.',
        invitation: serializeInvitation(result.invitation),
      });
    }

    const populated = await FamilyCircle.findOne({
      owner: result.invitation.inviter,
    }).populate('members.user', 'fullName email phone');

    return res.json({
      message: 'Invitation accepted.',
      invitation: serializeInvitation(result.invitation),
      familyCircleCompleted: result.inviterCompleted,
      recipientUserId: String(user._id),
      recipientFamilyCircleCompleted: result.recipientCompleted,
      familyCircle: serializeCircle(populated, result.inviterCompleted),
    });
  } catch (error) {
    return next(error);
  }
}

function acceptInvitation(req, res, next) {
  return respondToInvitation(req, res, next, 'accept');
}

function rejectInvitation(req, res, next) {
  return respondToInvitation(req, res, next, 'reject');
}

function acceptInvitationByCode(req, res, next) {
  const { value, errors } = validateInvitationCode(req.body);
  if (errors.length > 0) return validationFailed(res, errors);
  req.body.code = value.code;
  return respondToInvitation(req, res, next, 'accept');
}

function rejectInvitationByCode(req, res, next) {
  const { value, errors } = validateInvitationCode(req.body);
  if (errors.length > 0) return validationFailed(res, errors);
  req.body.code = value.code;
  return respondToInvitation(req, res, next, 'reject');
}

async function getFamilyCircle(req, res, next) {
  try {
    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(401).json({ error: 'Invalid access token.' });
    }

    const circle = await FamilyCircle.findOne({ owner: req.user._id }).populate(
      'members.user',
      'fullName email phone',
    );

    return res.json(serializeCircle(circle, user.familyCircleCompleted));
  } catch (error) {
    return next(error);
  }
}

async function getStatus(req, res, next) {
  try {
    const completed = await syncCompletionStatus(req.user._id);
    const circle = await FamilyCircle.findOne({ owner: req.user._id });

    return res.json({
      familyCircleCompleted: completed,
      acceptedContacts: circle ? circle.members.length : 0,
      requirement: 'At least one accepted emergency contact.',
    });
  } catch (error) {
    return next(error);
  }
}

async function getPendingInvitations(req, res, next) {
  try {
    const invitations = await Invitation.find({
      inviter: req.user._id,
      status: 'pending',
      expiresAt: { $gt: new Date() },
    }).sort({ createdAt: -1 });

    return res.json({ invitations: invitations.map(serializeInvitation) });
  } catch (error) {
    return next(error);
  }
}

async function getReceivedInvitations(req, res, next) {
  try {
    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(401).json({ error: 'Invalid access token.' });
    }

    const or = [{ inviteeUser: user._id }];
    if (user.email) or.push({ inviteeEmail: user.email });
    if (user.phone) or.push({ inviteePhone: user.phone });

    const invitations = await Invitation.find({
      status: 'pending',
      expiresAt: { $gt: new Date() },
      $or: or,
    }).sort({ createdAt: -1 });

    return res.json({ invitations: invitations.map(serializeInvitation) });
  } catch (error) {
    return next(error);
  }
}

async function removeMember(req, res, next) {
  try {
    const result = await withConsistency(async (session) => {
      const circle = await sessionQuery(
        FamilyCircle.findOne({ owner: req.user._id }),
        session,
      );
      if (!circle) {
        return { error: { status: 404, message: 'Family Circle not found.' } };
      }

      const membership = circle.members.find(
        (member) => String(member.user) === req.params.userId,
      );
      if (!membership) {
        return { error: { status: 404, message: 'Family member not found.' } };
      }

      try {
        await removeMemberFromCircle(req.user._id, req.params.userId, session);
        await removeMemberFromCircle(req.params.userId, req.user._id, session);
      } catch (error) {
        if (!session) {
          try {
            await addMemberToCircle(
              req.user._id,
              req.params.userId,
              membership.addedAt || new Date(),
            );
            await syncCompletionStatus(req.user._id);
          } catch (_) {
            // Best-effort compensation when transactions are unavailable.
          }
        }
        throw error;
      }

      const cancel = sessionQuery(
        Invitation.updateMany(
          {
            status: 'pending',
            $or: [
              { inviter: req.user._id, inviteeUser: req.params.userId },
              { inviter: req.params.userId, inviteeUser: req.user._id },
            ],
          },
          { $set: { status: 'cancelled', respondedAt: new Date() } },
        ),
        session,
      );
      await cancel;

      const ownerCompleted = await syncCompletionStatus(req.user._id, session);
      const memberCompleted = await syncCompletionStatus(req.params.userId, session);

      return { ownerCompleted, memberCompleted };
    });

    if (result.error) {
      return res.status(result.error.status).json({ error: result.error.message });
    }

    const populated = await FamilyCircle.findOne({ owner: req.user._id }).populate(
      'members.user',
      'fullName email phone',
    );

    return res.json({
      message: 'Family member removed.',
      familyCircleCompleted: result.ownerCompleted,
      removedMemberFamilyCircleCompleted: result.memberCompleted,
      familyCircle: serializeCircle(populated, result.ownerCompleted),
    });
  } catch (error) {
    return next(error);
  }
}

async function cancelInvitation(req, res, next) {
  try {
    const invitation = await Invitation.findOne({
      _id: req.params.id,
      inviter: req.user._id,
    });
    if (!invitation) {
      return res.status(404).json({ error: 'Invitation not found.' });
    }
    if (invitation.status !== 'pending') {
      return res.status(409).json({ error: 'This invitation has already been answered.' });
    }

    invitation.status = 'cancelled';
    invitation.respondedAt = new Date();
    await invitation.save();

    return res.json({
      message: 'Invitation cancelled.',
      invitation: serializeInvitation(invitation),
    });
  } catch (error) {
    return next(error);
  }
}

module.exports = {
  sendInvitation,
  acceptInvitation,
  rejectInvitation,
  acceptInvitationByCode,
  rejectInvitationByCode,
  getFamilyCircle,
  getStatus,
  getPendingInvitations,
  getReceivedInvitations,
  removeMember,
  cancelInvitation,
};
