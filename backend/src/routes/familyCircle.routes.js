const express = require('express');

const {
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
} = require('../controllers/familyCircle.controller');
const { authenticate } = require('../middleware/authenticate');
const validateIdParam = require('../middleware/validateIdParam');

const router = express.Router();

router.use(authenticate);

router.get('/', getFamilyCircle);
router.get('/status', getStatus);
router.get('/invitations/pending', getPendingInvitations);
router.get('/invitations/received', getReceivedInvitations);
router.post('/invitations', sendInvitation);
router.post('/invitations/accept', acceptInvitationByCode);
router.post('/invitations/reject', rejectInvitationByCode);
router.post('/invitations/:id/accept', validateIdParam('id', 'invitation id'), acceptInvitation);
router.post('/invitations/:id/reject', validateIdParam('id', 'invitation id'), rejectInvitation);
router.delete('/invitations/:id', validateIdParam('id', 'invitation id'), cancelInvitation);
router.delete('/members/:userId', validateIdParam('userId', 'user id'), removeMember);

module.exports = router;
