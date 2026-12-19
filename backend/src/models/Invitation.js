const mongoose = require('mongoose');

const invitationSchema = new mongoose.Schema(
  {
    inviter: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    inviteeUser: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
    inviteeEmail: {
      type: String,
      lowercase: true,
      trim: true,
      default: undefined,
    },
    inviteePhone: {
      type: String,
      trim: true,
      default: undefined,
    },
    codeHash: {
      type: String,
      required: true,
      unique: true,
    },
    status: {
      type: String,
      enum: ['pending', 'accepted', 'rejected', 'cancelled', 'expired'],
      default: 'pending',
      required: true,
    },
    expiresAt: {
      type: Date,
      required: true,
    },
    respondedAt: {
      type: Date,
      default: null,
    },
  },
  { timestamps: true },
);

invitationSchema.index({ inviter: 1, status: 1 });
invitationSchema.index({ inviteeUser: 1, status: 1 });
invitationSchema.index({ inviteeEmail: 1, status: 1 });
invitationSchema.index({ inviteePhone: 1, status: 1 });
invitationSchema.index(
  { inviter: 1, inviteeUser: 1 },
  {
    unique: true,
    partialFilterExpression: { status: 'pending', inviteeUser: { $type: 'objectId' } },
  },
);
invitationSchema.index(
  { inviter: 1, inviteeEmail: 1 },
  {
    unique: true,
    partialFilterExpression: { status: 'pending', inviteeEmail: { $type: 'string' } },
  },
);
invitationSchema.index(
  { inviter: 1, inviteePhone: 1 },
  {
    unique: true,
    partialFilterExpression: { status: 'pending', inviteePhone: { $type: 'string' } },
  },
);

const Invitation = mongoose.model('Invitation', invitationSchema);

module.exports = Invitation;
