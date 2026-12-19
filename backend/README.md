# Surakshya Sanchaya Backend

Node.js + Express + MongoDB API for the Surakshya Sanchaya Flutter app.

The backend now provides:

- Authentication with bcrypt password hashing, short-lived JWT access tokens,
  hashed refresh tokens with rotation and revocation.
- Family Circle emergency contacts with invitations, invitation codes,
  acceptance/rejection, member removal and setup status.
- Existing emergency report CRUD and multipart image uploads (endpoints and
  payloads preserved).

## Requirements

- Node.js 18 or newer
- A running MongoDB instance (local or Atlas)

## Setup

```powershell
cd backend
Copy-Item .env.example .env
npm install
npm start
```

Generate both JWT secrets with:

```powershell
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```

Use two different values for `JWT_ACCESS_SECRET` and `JWT_REFRESH_SECRET`.

## Environment variables

| Variable                   | Purpose                                           |
| -------------------------- | ------------------------------------------------- |
| `PORT`                     | Express port (default `3000`)                     |
| `MONGODB_URI`              | MongoDB connection string                         |
| `JWT_ACCESS_SECRET`        | Secret used to sign access tokens (32+ chars)     |
| `JWT_REFRESH_SECRET`       | Secret used to sign refresh tokens (32+ chars)    |
| `ACCESS_TOKEN_TTL`         | Access token lifetime (default `15m`)             |
| `REFRESH_TOKEN_TTL`        | Refresh token lifetime (default `7d`)             |
| `AUTH_RATE_LIMIT_WINDOW_MS`| Auth rate-limit window in ms (default `900000`)   |
| `AUTH_RATE_LIMIT_MAX`      | Auth requests per IP per window (default `20`)    |
| `INVITATION_TTL_DAYS`      | Invitation code lifetime in days (default `7`)    |

Secrets are read from `.env` only. No token, password or secret is logged.

## New dependencies

- `bcryptjs` — password hashing
- `jsonwebtoken` — signed access/refresh tokens
- `express-rate-limit` — rate limiting for auth endpoints
- `supertest` (dev) — HTTP integration tests

## Authentication endpoints

### `POST /api/auth/register`

```json
{
  "fullName": "Aarav Sharma",
  "email": "aarav@example.com",
  "phone": "+9779800000000",
  "password": "Password123!",
  "confirmPassword": "Password123!"
}
```

- `phone` is optional; it allows later Family Circle invitations by phone.
- `role` cannot be supplied. New accounts always get `role: "user"`.
- `confirmPassword` is validated but never stored.
- `201` returns:

```json
{
  "message": "Account created.",
  "user": {
    "id": "6750f...",
    "fullName": "Aarav Sharma",
    "email": "aarav@example.com",
    "phone": "+9779800000000",
    "role": "user",
    "familyCircleCompleted": false
  },
  "accessToken": "<jwt>",
  "refreshToken": "<jwt>",
  "expiresIn": "15m"
}
```

Errors: `400` for invalid fields or mismatched confirmation, `409` for a
duplicate email/phone.

### `POST /api/auth/login`

```json
{ "email": "aarav@example.com", "password": "Password123!" }
```

`200` returns the same `user`, `accessToken`, `refreshToken` and `expiresIn`
shape as registration (without `message`). Incorrect credentials return `401`
with `{ "error": "Invalid email or password." }`.

### `GET /api/auth/me`

Header: `Authorization: Bearer <accessToken>`

`200`:

```json
{
  "user": {
    "id": "6750f...",
    "fullName": "Aarav Sharma",
    "email": "aarav@example.com",
    "phone": "+9779800000000",
    "role": "user",
    "familyCircleCompleted": false
  }
}
```

Missing, expired or invalid access tokens return `401`.

### `POST /api/auth/refresh`

Rotates the refresh token: the old session is revoked and a new access and
refresh token pair is returned.

```json
{ "refreshToken": "<current refresh token>" }
```

`200` returns `{ "user": {...}, "accessToken": "<jwt>", "refreshToken": "<jwt>", "expiresIn": "15m" }`.
Replaying an already-used refresh token revokes all active refresh sessions for
that user and returns `401`.

### `POST /api/auth/logout`

```json
{ "refreshToken": "<current refresh token>" }
```

`200` returns `{ "message": "Logged out." }`. The current refresh session is
revoked; the token cannot be used at `/api/auth/refresh` afterwards.

Only the SHA-256 hash of each refresh token is stored, in the `refreshsessions`
collection. Raw tokens are never stored.

## Family Circle endpoints

All Family Circle endpoints require `Authorization: Bearer <accessToken>`.
They are for emergency contacts only — there is no public user search.

### `POST /api/family-circle/invitations`

Send an invitation to a registered account by email or phone:

```json
{ "email": "bikash@example.com" }
```

or

```json
{ "phone": "+9779800000001" }
```

`201`:

```json
{
  "message": "Invitation sent.",
  "invitation": {
    "id": "6750f...",
    "inviterId": "6750e...",
    "inviteeUserId": "6750d...",
    "inviteeEmail": "bikash@example.com",
    "inviteePhone": null,
    "status": "pending",
    "expiresAt": "2026-12-26T10:00:00.000Z",
    "createdAt": "2026-12-19T10:00:00.000Z",
    "respondedAt": null
  }
}
```

If no registered account matches, the response also contains `code`, a unique
secure code that expires after `INVITATION_TTL_DAYS`. Share it out-of-band with
the recipient; only its hash is stored on the server.

Errors: `400` for self-invitations or invalid targets, `409` for duplicates,
`401` when no/invalid access token is supplied.

### `GET /api/family-circle/invitations/pending`

Returns invitations you sent that are still pending:

```json
{ "invitations": [{ "id": "...", "status": "pending", "...": "..." }] }
```

### `GET /api/family-circle/invitations/received`

Returns pending invitations addressed to the authenticated user's email, phone
or user ID.

### `POST /api/family-circle/invitations/:id/accept`

Accept by invitation ID (registered recipient):

```json
{}
```

### `POST /api/family-circle/invitations/:id/reject`

Reject by invitation ID. Both accept/reject return the updated `invitation`.
Accept also returns the inviter's updated `familyCircle` and
`familyCircleCompleted` flag, plus `recipientUserId` and
`recipientFamilyCircleCompleted`.

Accepting is reciprocal: both users are added to each other's Family Circle and
both completion flags are updated. Rejecting adds no membership. Duplicate
relationships and duplicate pending invitations are rejected; MongoDB
transactions are used when the deployment supports them, otherwise idempotent
updates with best-effort compensation are used.

### `POST /api/family-circle/invitations/accept`

Accept an unregistered-recipient code after the recipient has registered:

```json
{ "code": "<invitation code>" }
```

### `POST /api/family-circle/invitations/reject`

Reject an invitation by code with the same body.

A recipient can only respond to invitations addressed to them. A user cannot
respond to their own invitation. Expired or already answered invitations are
rejected.

### `GET /api/family-circle`

`200`:

```json
{
  "ownerId": "6750e...",
  "members": [
    {
      "userId": "6750d...",
      "fullName": "Bikash Thapa",
      "email": "bikash@example.com",
      "phone": null,
      "addedAt": "2026-12-19T10:05:00.000Z"
    }
  ],
  "count": 1,
  "familyCircleCompleted": true
}
```

### `GET /api/family-circle/status`

```json
{
  "familyCircleCompleted": true,
  "acceptedContacts": 1,
  "requirement": "At least one accepted emergency contact."
}
```

The flag is also included in `/api/auth/me`, login and refresh responses. It is
set to `true` on the first accepted invitation for either user and back to
`false` when that user's last accepted member is removed.

### `DELETE /api/family-circle/members/:userId`

Removes the relationship from both users' Family Circles. Only the owner of the
circle identified by the request can trigger removal.

```json
{
  "message": "Family member removed.",
  "familyCircleCompleted": false,
  "removedMemberFamilyCircleCompleted": false,
  "familyCircle": { "members": [], "count": 0, "...": "..." }
}
```

### `DELETE /api/family-circle/invitations/:id`

Cancels one of the authenticated user's own pending invitations.

## Existing report endpoints (preserved)

- `GET /api/health`
- `POST /api/reports`
- `GET /api/reports`
- `GET /api/reports/:id`
- `PUT /api/reports/:id`
- `POST /api/reports/:id/images`
- `GET /uploads/:filename`
- `DELETE /api/reports/:id`

Request and response formats are unchanged. Postman tests in the original
collection continue to work without a token.

Authentication change for reports:

1. Offline/anonymous report creation still works exactly as before.
2. When a valid access token is supplied, the new report is associated with
   that user via an optional `userId` field. This field is only returned when
   present, so anonymous responses are unchanged.
3. Reports with a `userId` can only be updated, have images uploaded, or be
   deleted by that same user. Requests without a token receive `401`; other
   users receive `403`.
4. Reports without `userId` keep their previous open behaviour.
5. Image upload still accepts up to 10 JPEG/PNG/WebP files in the `photos`
   field (10 MB each), stores files in `backend/uploads/` and saves only
   `/uploads/...` URLs.

## Testing

Automated integration tests cover registration, duplicate registration, login,
wrong passwords, protected routes, expired tokens, refresh rotation/revocation,
logout, all Family Circle operations, existing report APIs and image upload:

```powershell
npm test
```

The test suite uses a temporary MongoDB database and drops it afterwards. It
requires a local MongoDB instance.

Postman:

- `postman/SurakshyaSanchaya.postman_collection.json` — original report and
  image-upload collection (unchanged).
- `postman/AuthFamilyCircle.postman_collection.json` — new auth and Family
  Circle examples with variables and test scripts.
- `POSTMAN_GUIDE.md` — full walkthrough for both collections.

## Honest limitations

- Invitation codes are generated and stored, but the backend does not send
  email, SMS or push notifications. The inviter must share the code.
- Session revocation is per refresh session; replaying a rotated refresh token
  revokes all refresh sessions for that user.
- There is no admin login, public name-based user search, or Google Nearby
  Connections integration (all explicitly out of scope).
- Incoming invitations for an unregistered email/phone are matched to an
  account only when the new account uses that exact normalized email/phone.
