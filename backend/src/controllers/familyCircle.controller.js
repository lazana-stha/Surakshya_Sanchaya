const mongoose = require('mongoose');

const FamilyCircle = require('../models/FamilyCircle');
const Invitation = require('../models/Invitation');
const User = require('../models/User');
const tokens = require('../config/tokens');
const {
  validateInvitationTarget,
  validateInvitationCode,
} = require('../validators/auth.validator');

const INVITATION_TTL_DAYS =
  Number(process.env.INVITATION_TTL_DAYS) || 7;

function validationFailed(res, errors) {
  return res.status(400).json({ error: 'Invalid request.', details: errors });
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

async function syncCompletionStatus(ownerId) {
  const circle = await FamilyCircle.findOne({ owner: ownerId });
  const completed = Boolean(circle && circle.members.length > 0);
  await User.findByIdAndUpdate(ownerId, {
    $set: { familyCircleCompleted: completed },
  });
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
    const targetQuery = value.email ? { email: value.email } : { phone: value.phone };
    const targetUser = await User.findOne(targetQuery);

    if (targetUser && String(targetUser._id) === String(inviterId)) {
      return res.status(400).json({ error: 'You cannot invite yourself.' });
    }

    const circle = await FamilyCircle.findOne({ owner: inviterId });
    if (
      targetUser &&
      circle &&
      circle.members.some(
        (member) => String(member.user) === String(targetUser._id),
      )
    ) {
      return res.status(409).json({ error: 'This user is already in your Family Circle.' });
    }

    const duplicateOr = [];
    if (value.email) duplicateOr.push({ inviteeEmail: value.email });
    if (value.phone) duplicateOr.push({ inviteePhone: value.phone });
    if (targetUser) duplicateOr.push({ inviteeUser: targetUser._id });

    const duplicate = await Invitation.findOne({
      inviter: inviterId,
      status: 'pending',
      $or: duplicateOr,
    });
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

    if (invitation.status !== 'pending') {
      return res.status(409).json({ error: 'This invitation has already been answered.' });
    }

    if (invitation.expiresAt <= new Date()) {
      invitation.status = 'expired';
      invitation.respondedAt = new Date();
      await invitation.save();
      return res.status(410).json({ error: 'This invitation has expired.' });
    }

    invitation.inviteeUser = user._id;
    invitation.respondedAt = new Date();

    if (action === 'reject') {
      invitation.status = 'rejected';
      await invitation.save();
      return res.json({
        message: 'Invitation rejected.',
        invitation: serializeInvitation(invitation),
      });
    }

    let circle = await FamilyCircle.findOne({ owner: invitation.inviter });
    if (
      circle &&
      circle.members.some(
        (member) => String(member.user) === String(user._id),
      )
    ) {
      return res.status(409).json({ error: 'This user is already in your Family Circle.' });
    }

    if (!circle) {
      circle = await FamilyCircle.create({
        owner: invitation.inviter,
        members: [{ user: user._id }],
      });
    } else {
      circle.members.push({ user: user._id });
      await circle.save();
    }

    invitation.status = 'accepted';
    await invitation.save();

    const completed = await syncCompletionStatus(invitation.inviter);
    const populated = await FamilyCircle.findById(circle._id).populate(
      'members.user',
      'fullName email phone',
    );

    return res.json({
      message: 'Invitation accepted.',
      invitation: serializeInvitation(invitation),
      familyCircleCompleted: completed,
      familyCircle: serializeCircle(populated, completed),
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
    const circle = await FamilyCircle.findOne({ owner: req.user._id });
    if (!circle) {
      return res.status(404).json({ error: 'Family Circle not found.' });
    }

    const memberIndex = circle.members.findIndex(
      (member) => String(member.user) === req.params.userId,
    );
    if (memberIndex === -1) {
      return res.status(404).json({ error: 'Family member not found.' });
    }

    circle.members.splice(memberIndex, 1);
    await circle.save();

    await Invitation.updateMany(
      {
        inviter: req.user._id,
        inviteeUser: req.params.userId,
        status: 'pending',
      },
      { $set: { status: 'cancelled', respondedAt: new Date() } },
    );

    const completed = await syncCompletionStatus(req.user._id);
    return res.json({
      message: 'Family member removed.',
      familyCircleCompleted: completed,
      familyCircle: serializeCircle(circle, completed),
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
