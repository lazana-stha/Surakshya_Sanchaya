const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const jwt = require('jsonwebtoken');
const mongoose = require('mongoose');
const request = require('supertest');

process.env.JWT_ACCESS_SECRET = 'test-access-secret-that-is-long-enough-123456';
process.env.JWT_REFRESH_SECRET = 'test-refresh-secret-that-is-long-enough-123456';
process.env.ACCESS_TOKEN_TTL = '15m';
process.env.REFRESH_TOKEN_TTL = '7d';
process.env.AUTH_RATE_LIMIT_MAX = '1000';
process.env.MONGODB_URI = `mongodb://127.0.0.1:27017/surakshya_auth_test_${Date.now()}`;

const app = require('../src/app');
const { connectDatabase } = require('../src/config/db');
const { uploadsDir } = require('../src/config/upload');

const PNG = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  'base64',
);

function bearer(token) {
  return { Authorization: `Bearer ${token}` };
}

async function registerUser(fullName, email, phone) {
  const body = { fullName, email, password: 'Password123!', confirmPassword: 'Password123!' };
  if (phone) body.phone = phone;

  const res = await request(app).post('/api/auth/register').send(body);
  assert.equal(res.status, 201, JSON.stringify(res.body));
  return res.body;
}

function reportPayload() {
  return {
    type: 'flood',
    status: 'emergency',
    name: 'Postman Reporter',
    description: 'River overflowing near the bridge.',
    latitude: 27.7172,
    longitude: 85.324,
    photoPaths: ['1712345678901234_0'],
    createdAt: new Date().toISOString(),
    syncStatus: 'pending',
  };
}

test('authentication, family circle and preserved report/upload flows', async (t) => {
  await connectDatabase();
  const tempFiles = [];
  const uploadedFiles = [];

  try {
    let userA;
    let userB;
    let userC;
    let userE;
    let tokensA;
    let tokensB;

    await t.test('1-4: registration, duplicate rejection, login and protected routes', async () => {
      userA = await registerUser('Aarav Sharma', `aarav.${Date.now()}@example.com`);
      assert.equal(userA.user.role, 'user');
      assert.equal(userA.user.familyCircleCompleted, false);
      assert.equal(userA.user.password, undefined);
      assert.ok(userA.accessToken && userA.refreshToken);

      const duplicate = await request(app)
        .post('/api/auth/register')
        .send({
          fullName: 'Duplicate User',
          email: userA.user.email,
          password: 'Password123!',
          confirmPassword: 'Password123!',
        });
      assert.equal(duplicate.status, 409);

      const badConfirm = await request(app)
        .post('/api/auth/register')
        .send({
          fullName: 'Bad Confirm',
          email: `bad.${Date.now()}@example.com`,
          password: 'Password123!',
          confirmPassword: 'SomethingElse123!',
        });
      assert.equal(badConfirm.status, 400);

      const login = await request(app)
        .post('/api/auth/login')
        .send({ email: userA.user.email, password: 'Password123!' });
      assert.equal(login.status, 200, JSON.stringify(login.body));
      assert.ok(login.body.accessToken && login.body.refreshToken);
      tokensA = login.body;

      const badLogin = await request(app)
        .post('/api/auth/login')
        .send({ email: userA.user.email, password: 'WrongPassword123!' });
      assert.equal(badLogin.status, 401);

      const noToken = await request(app).get('/api/auth/me');
      assert.equal(noToken.status, 401);

      const withToken = await request(app)
        .get('/api/auth/me')
        .set(bearer(tokensA.accessToken));
      assert.equal(withToken.status, 200);
      assert.equal(withToken.body.user.email, userA.user.email);

      const circleNoToken = await request(app).get('/api/family-circle');
      assert.equal(circleNoToken.status, 401);
    });

    await t.test('5-8: expired access token, rotation, logout and revocation', async () => {
      const expired = jwt.sign(
        { sub: userA.user.id, role: 'user', type: 'access' },
        process.env.JWT_ACCESS_SECRET,
        { algorithm: 'HS256', expiresIn: '-1s' },
      );

      const expiredRes = await request(app).get('/api/auth/me').set(bearer(expired));
      assert.equal(expiredRes.status, 401);
      assert.equal(expiredRes.body.error, 'Access token expired.');

      const refreshed = await request(app)
        .post('/api/auth/refresh')
        .send({ refreshToken: tokensA.refreshToken });
      assert.equal(refreshed.status, 200, JSON.stringify(refreshed.body));
      assert.notEqual(refreshed.body.refreshToken, tokensA.refreshToken);
      assert.ok(refreshed.body.accessToken);

      const replay = await request(app)
        .post('/api/auth/refresh')
        .send({ refreshToken: tokensA.refreshToken });
      assert.equal(replay.status, 401);

      tokensA = refreshed.body;

      const logout = await request(app)
        .post('/api/auth/logout')
        .send({ refreshToken: tokensA.refreshToken });
      assert.equal(logout.status, 200);

      const revoked = await request(app)
        .post('/api/auth/refresh')
        .send({ refreshToken: tokensA.refreshToken });
      assert.equal(revoked.status, 401);

      const relogin = await request(app)
        .post('/api/auth/login')
        .send({ email: userA.user.email, password: 'Password123!' });
      assert.equal(relogin.status, 200);
      tokensA = relogin.body;
    });

    await t.test('9-11: invitations, acceptance, rejection and duplicates', async () => {
      userB = await registerUser('Bikash Thapa', `bikash.${Date.now()}@example.com`);
      userC = await registerUser('Chaya Gurung', `chaya.${Date.now()}@example.com`);
      tokensB = {
        accessToken: userB.accessToken,
        refreshToken: userB.refreshToken,
      };

      const inviteB = await request(app)
        .post('/api/family-circle/invitations')
        .set(bearer(tokensA.accessToken))
        .send({ email: userB.user.email });
      assert.equal(inviteB.status, 201, JSON.stringify(inviteB.body));
      assert.equal(inviteB.body.invitation.inviteeUserId, userB.user.id);

      const acceptB = await request(app)
        .post(`/api/family-circle/invitations/${inviteB.body.invitation.id}/accept`)
        .set(bearer(tokensB.accessToken))
        .send({});
      assert.equal(acceptB.status, 200, JSON.stringify(acceptB.body));
      assert.equal(acceptB.body.familyCircleCompleted, true);
      assert.equal(acceptB.body.recipientFamilyCircleCompleted, true);
      assert.equal(acceptB.body.recipientUserId, userB.user.id);

      const circleB = await request(app)
        .get('/api/family-circle')
        .set(bearer(tokensB.accessToken));
      assert.equal(circleB.status, 200);
      assert.equal(circleB.body.count, 1);
      assert.equal(circleB.body.familyCircleCompleted, true);
      assert.ok(
        circleB.body.members.some((member) => member.userId === userA.user.id),
      );

      const statusB = await request(app)
        .get('/api/family-circle/status')
        .set(bearer(tokensB.accessToken));
      assert.equal(statusB.body.familyCircleCompleted, true);
      assert.equal(statusB.body.acceptedContacts, 1);

      const meB = await request(app)
        .get('/api/auth/me')
        .set(bearer(tokensB.accessToken));
      assert.equal(meB.body.user.familyCircleCompleted, true);

      const secondAccept = await request(app)
        .post(`/api/family-circle/invitations/${inviteB.body.invitation.id}/accept`)
        .set(bearer(tokensB.accessToken))
        .send({});
      assert.equal(secondAccept.status, 409);

      const meA = await request(app)
        .get('/api/auth/me')
        .set(bearer(tokensA.accessToken));
      assert.equal(meA.body.user.familyCircleCompleted, true);

      const loginA = await request(app)
        .post('/api/auth/login')
        .send({ email: userA.user.email, password: 'Password123!' });
      assert.equal(loginA.status, 200);
      assert.equal(loginA.body.user.familyCircleCompleted, true);
      tokensA = loginA.body;

      const duplicateMember = await request(app)
        .post('/api/family-circle/invitations')
        .set(bearer(tokensA.accessToken))
        .send({ email: userB.user.email });
      assert.equal(duplicateMember.status, 409);

      const reverseDuplicate = await request(app)
        .post('/api/family-circle/invitations')
        .set(bearer(tokensB.accessToken))
        .send({ email: userA.user.email });
      assert.equal(reverseDuplicate.status, 409);

      const selfInvite = await request(app)
        .post('/api/family-circle/invitations')
        .set(bearer(tokensA.accessToken))
        .send({ email: userA.user.email });
      assert.equal(selfInvite.status, 400);

      const duplicatePending = await request(app)
        .post('/api/family-circle/invitations')
        .set(bearer(tokensA.accessToken))
        .send({ email: `pending.${Date.now()}@example.com` });
      assert.equal(duplicatePending.status, 201);
      const duplicateAgain = await request(app)
        .post('/api/family-circle/invitations')
        .set(bearer(tokensA.accessToken))
        .send({ email: duplicatePending.body.invitation.inviteeEmail });
      assert.equal(duplicateAgain.status, 409);

      const inviteC = await request(app)
        .post('/api/family-circle/invitations')
        .set(bearer(tokensA.accessToken))
        .send({ email: userC.user.email });
      assert.equal(inviteC.status, 201);

      const rejectC = await request(app)
        .post(`/api/family-circle/invitations/${inviteC.body.invitation.id}/reject`)
        .set(bearer(userC.accessToken))
        .send({});
      assert.equal(rejectC.status, 200);
      assert.equal(rejectC.body.invitation.status, 'rejected');

      const circleC = await request(app)
        .get('/api/family-circle')
        .set(bearer(userC.accessToken));
      assert.equal(circleC.status, 200);
      assert.equal(circleC.body.count, 0);
      assert.equal(circleC.body.familyCircleCompleted, false);

      const statusC = await request(app)
        .get('/api/family-circle/status')
        .set(bearer(userC.accessToken));
      assert.equal(statusC.body.familyCircleCompleted, false);

      const aCircleAfterReject = await request(app)
        .get('/api/family-circle')
        .set(bearer(tokensA.accessToken));
      assert.equal(aCircleAfterReject.body.count, 1);
      assert.ok(
        !aCircleAfterReject.body.members.some(
          (member) => member.userId === userC.user.id,
        ),
      );

      const unauthorizedAccept = await request(app)
        .post(`/api/family-circle/invitations/${inviteC.body.invitation.id}/accept`)
        .set(bearer(tokensB.accessToken))
        .send({});
      assert.equal(unauthorizedAccept.status, 403);

      const pending = await request(app)
        .get('/api/family-circle/invitations/pending')
        .set(bearer(tokensA.accessToken));
      assert.equal(pending.status, 200);
      assert.ok(pending.body.invitations.length >= 1);
    });

    await t.test('12: code invitation, retrieval and removal', async () => {
      const phone = `+98${Date.now().toString().slice(-9)}`;
      const invite_by_phone = await request(app)
        .post('/api/family-circle/invitations')
        .set(bearer(tokensA.accessToken))
        .send({ phone });
      assert.equal(invite_by_phone.status, 201, JSON.stringify(invite_by_phone.body));
      assert.ok(invite_by_phone.body.code);

      userE = await registerUser(
        'Elena Karki',
        `elena.${Date.now()}@example.com`,
        phone,
      );

      const received = await request(app)
        .get('/api/family-circle/invitations/received')
        .set(bearer(userE.accessToken));
      assert.equal(received.status, 200);
      assert.ok(
        received.body.invitations.some(
          (invitation) => invitation.inviteePhone === phone,
        ),
      );

      const acceptByCode = await request(app)
        .post('/api/family-circle/invitations/accept')
        .set(bearer(userE.accessToken))
        .send({ code: invite_by_phone.body.code });
      assert.equal(acceptByCode.status, 200, JSON.stringify(acceptByCode.body));
      assert.equal(acceptByCode.body.recipientFamilyCircleCompleted, true);
      assert.equal(acceptByCode.body.recipientUserId, userE.user.id);

      const circleE = await request(app)
        .get('/api/family-circle')
        .set(bearer(userE.accessToken));
      assert.equal(circleE.status, 200);
      assert.equal(circleE.body.count, 1);
      assert.equal(circleE.body.familyCircleCompleted, true);
      assert.ok(
        circleE.body.members.some((member) => member.userId === userA.user.id),
      );

      const statusE = await request(app)
        .get('/api/family-circle/status')
        .set(bearer(userE.accessToken));
      assert.equal(statusE.body.familyCircleCompleted, true);

      const circle = await request(app)
        .get('/api/family-circle')
        .set(bearer(tokensA.accessToken));
      assert.equal(circle.status, 200);
      assert.equal(circle.body.count, 2);
      assert.ok(circle.body.members.some((member) => member.email === userB.user.email));
      assert.ok(circle.body.members.some((member) => member.email === userE.user.email));

      const status = await request(app)
        .get('/api/family-circle/status')
        .set(bearer(tokensA.accessToken));
      assert.equal(status.body.familyCircleCompleted, true);
      assert.equal(status.body.acceptedContacts, 2);

      const removeB = await request(app)
        .delete(`/api/family-circle/members/${userB.user.id}`)
        .set(bearer(tokensA.accessToken));
      assert.equal(removeB.status, 200);
      assert.equal(removeB.body.familyCircleCompleted, true);
      assert.equal(removeB.body.removedMemberFamilyCircleCompleted, false);

      const circleBAfterRemoval = await request(app)
        .get('/api/family-circle')
        .set(bearer(tokensB.accessToken));
      assert.equal(circleBAfterRemoval.body.count, 0);
      assert.equal(circleBAfterRemoval.body.familyCircleCompleted, false);

      const statusBAfterRemoval = await request(app)
        .get('/api/family-circle/status')
        .set(bearer(tokensB.accessToken));
      assert.equal(statusBAfterRemoval.body.familyCircleCompleted, false);

      const aCircleAfterRemoveB = await request(app)
        .get('/api/family-circle')
        .set(bearer(tokensA.accessToken));
      assert.equal(aCircleAfterRemoveB.body.count, 1);
      assert.ok(
        aCircleAfterRemoveB.body.members.some(
          (member) => member.userId === userE.user.id,
        ),
      );

      const removeE = await request(app)
        .delete(`/api/family-circle/members/${userE.user.id}`)
        .set(bearer(tokensA.accessToken));
      assert.equal(removeE.status, 200);
      assert.equal(removeE.body.familyCircleCompleted, false);
      assert.equal(removeE.body.removedMemberFamilyCircleCompleted, false);

      const circleEAfterRemoval = await request(app)
        .get('/api/family-circle')
        .set(bearer(userE.accessToken));
      assert.equal(circleEAfterRemoval.body.count, 0);
      assert.equal(circleEAfterRemoval.body.familyCircleCompleted, false);

      const aCircleAfterRemoveE = await request(app)
        .get('/api/family-circle')
        .set(bearer(tokensA.accessToken));
      assert.equal(aCircleAfterRemoveE.body.count, 0);
      assert.equal(aCircleAfterRemoveE.body.familyCircleCompleted, false);

      const forbiddenRemoval = await request(app)
        .delete(`/api/family-circle/members/${userB.user.id}`)
        .set(bearer(tokensB.accessToken));
      assert.equal(forbiddenRemoval.status, 404);
    });

    await t.test('13: existing report and image flows remain compatible', async () => {
      const created = await request(app).post('/api/reports').send(reportPayload());
      assert.equal(created.status, 201, JSON.stringify(created.body));
      assert.equal(created.body.userId, undefined);
      const reportId = created.body._id;

      const listed = await request(app).get('/api/reports');
      assert.equal(listed.status, 200);
      assert.ok(Array.isArray(listed.body));

      const fetched = await request(app).get(`/api/reports/${reportId}`);
      assert.equal(fetched.status, 200);

      const updated = await request(app)
        .put(`/api/reports/${reportId}`)
        .send({ status: 'safe', description: 'Updated from Postman.' });
      assert.equal(updated.status, 200);
      assert.equal(updated.body.status, 'safe');

      const tempFile = path.join(os.tmpdir(), `surakshya-test-${Date.now()}.png`);
      fs.writeFileSync(tempFile, PNG);
      tempFiles.push(tempFile);

      const uploaded = await request(app)
        .post(`/api/reports/${reportId}/images`)
        .attach('photos', tempFile);
      assert.equal(uploaded.status, 201, JSON.stringify(uploaded.body));
      const photoUrl = uploaded.body.photoUrls[0];
      uploadedFiles.push(path.join(uploadsDir, path.basename(photoUrl)));

      const image = await request(app).get(photoUrl);
      assert.equal(image.status, 200);
      assert.match(image.headers['content-type'], /image\/png/);

      const deleted = await request(app).delete(`/api/reports/${reportId}`);
      assert.equal(deleted.status, 200);
      assert.equal(fs.existsSync(uploadedFiles[uploadedFiles.length - 1]), false);

      const invalidId = await request(app).get('/api/reports/not-a-valid-id');
      assert.equal(invalidId.status, 400);
      assert.equal(invalidId.body.error, 'Invalid report id.');
    });

    await t.test('14: authenticated reports get ownership checks', async () => {
      const created = await request(app)
        .post('/api/reports')
        .set(bearer(tokensA.accessToken))
        .send(reportPayload());
      assert.equal(created.status, 201);
      assert.equal(created.body.userId, userA.user.id);
      const reportId = created.body._id;

      const forbidden = await request(app)
        .put(`/api/reports/${reportId}`)
        .set(bearer(tokensB.accessToken))
        .send({ status: 'safe' });
      assert.equal(forbidden.status, 403);

      const anonymousForbidden = await request(app)
        .put(`/api/reports/${reportId}`)
        .send({ status: 'safe' });
      assert.equal(anonymousForbidden.status, 401);

      const allowed = await request(app)
        .put(`/api/reports/${reportId}`)
        .set(bearer(tokensA.accessToken))
        .send({ status: 'safe' });
      assert.equal(allowed.status, 200);

      const deletedByOther = await request(app)
        .delete(`/api/reports/${reportId}`)
        .set(bearer(tokensB.accessToken));
      assert.equal(deletedByOther.status, 403);

      const deletedByOwner = await request(app)
        .delete(`/api/reports/${reportId}`)
        .set(bearer(tokensA.accessToken));
      assert.equal(deletedByOwner.status, 200);
    });
  } finally {
    for (const file of [...tempFiles, ...uploadedFiles]) {
      try {
        fs.unlinkSync(file);
      } catch (_) {
        // Already removed.
      }
    }
    await mongoose.connection.dropDatabase();
    await mongoose.disconnect();
  }
});
