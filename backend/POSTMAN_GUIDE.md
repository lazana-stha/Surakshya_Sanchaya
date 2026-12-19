# Testing the Surakshya Sanchaya API with Postman

This guide walks through every endpoint, including image upload, and explains
how to confirm the data really reached MongoDB.

The importable collection is:

`postman/SurakshyaSanchaya.postman_collection.json`

## 1. Prerequisites

- MongoDB is running and `backend/.env` has a valid `MONGODB_URI`.
- Backend dependencies are installed (`npm install` in `backend`).
- The API is running:

```powershell
cd D:\FYP\SurakshyaSanchaya\backend
npm start
```

Expected terminal output:

```
Connecting to MongoDB...
MongoDB connected
Surakshya Sanchaya API listening on http://localhost:3000
```

Leave that terminal open. Every request is logged there as
`METHOD /path -> status (durationMs)`.

## 2. Import the collection

1. Open Postman.
2. **Import** -> **File** -> select
   `backend/postman/SurakshyaSanchaya.postman_collection.json`.
3. Open the **Surakshya Sanchaya API** collection.

### Collection variables

| Variable    | Value                     | Purpose                             |
| ----------- | ------------------------- | ----------------------------------- |
| `baseUrl`   | `http://localhost:3000`   | API address                         |
| `reportId`  | *(empty)*                 | Set automatically by **Create Report** |
| `photoUrl`  | *(empty)*                 | Set automatically by **Upload Report Images** |

You usually do not edit `reportId` or `photoUrl`; the collection's test scripts
fill them from responses. Only change `baseUrl` if the API runs elsewhere.

## 3. Run order

Run the folders top to bottom. The collection is ordered so each request has
the data it needs:

1. **Health** -> `GET /api/health`
2. **Reports**
   - Create Report
   - List Reports
   - Get Report by ID
   - Update Report
3. **Images**
   - Upload Report Images
   - Get Uploaded Image
4. **Cleanup & Validation**
   - Delete Report
   - Create Report - Invalid Body
   - Get Report - Invalid ObjectId

To run everything at once: select the collection -> **Run** -> **Run Surakshya
Sanchaya API**. All tests should pass.

> **Important:** run **Create Report** first. It stores the Mongo `_id` in
> `{{reportId}}`, which the Get, Update, Upload and Delete requests use.

## 4. Endpoint reference

### Health

`GET {{baseUrl}}/api/health`

No headers or body.

Expected `200`:

```json
{ "status": "ok" }
```

### Create a report

`POST {{baseUrl}}/api/reports`

Header: `Content-Type: application/json`

Body:

```json
{
  "type": "flood",
  "status": "emergency",
  "name": "Sita Sharma",
  "description": "River overflowing near the bridge.",
  "latitude": 27.7172,
  "longitude": 85.324,
  "photoPaths": ["1712345678901234_0"],
  "createdAt": "2026-12-04T10:15:00.000Z",
  "syncStatus": "pending"
}
```

- `type`: `landslide`, `flood`, `earthquake`, or `fire`.
- `status`: `safe` or `emergency`.
- `name`: required, max 60 characters.
- `description`: optional, max 500 characters.
- `latitude` / `longitude`: nullable, range-checked.
- `photoPaths`: device-local photo IDs from Flutter (not file bytes).
- `createdAt`: required ISO date from the client.
- `reportId`: optional idempotency key; the server generates one if omitted.

Expected `201`:

```json
{
  "_id": "6750f...",
  "reportId": "4f2c...",
  "type": "flood",
  "status": "emergency",
  "name": "Sita Sharma",
  "description": "River overflowing near the bridge.",
  "latitude": 27.7172,
  "longitude": 85.324,
  "photoPaths": ["1712345678901234_0"],
  "photoUrls": [],
  "createdAt": "2026-12-04T10:15:00.000Z",
  "updatedAt": "2026-12-04T10:16:00.000Z",
  "syncStatus": "pending"
}
```

The test script saves `_id` into `{{reportId}}` automatically.

### List reports

`GET {{baseUrl}}/api/reports`

Expected `200`: an array of reports, newest first by `createdAt`.

### Get one report

`GET {{baseUrl}}/api/reports/{{reportId}}`

Expected `200`: the matching report.
Expected `400` with `{ "error": "Invalid report id." }` for a malformed id.
Expected `404` with `{ "error": "Report not found." }` for an unknown id.

### Update a report

`PUT {{baseUrl}}/api/reports/{{reportId}}`

Header: `Content-Type: application/json`

Body (send only the fields to change):

```json
{
  "status": "safe",
  "description": "Updated from Postman.",
  "latitude": 27.718
}
```

Expected `200`: the updated report with a fresh `updatedAt`.
Expected `400` when the body is empty or invalid.

`reportId` is immutable.

### Upload images

`POST {{baseUrl}}/api/reports/{{reportId}}/images`

In Postman:

1. **Body** -> **form-data**.
2. Add a key named `photos` and set its type to **File**.
3. Select one or more JPEG, PNG or WebP files (max 10 files, 10 MB each).
4. Do **not** add a `Content-Type` header manually; Postman sets the multipart
   boundary for you.

Expected `201`:

```json
{
  "message": "Images uploaded.",
  "photoUrls": ["/uploads/1796407100061-c1e149e7-....png"],
  "report": {
    "_id": "6750f...",
    "photoUrls": ["/uploads/1796407100061-c1e149e7-....png"],
    "...": "..."
  }
}
```

The test script saves the first URL into `{{photoUrl}}`.

Expected `400` when no file is sent, the file type is unsupported, or a limit is
exceeded. Expected `404` when the report does not exist (the uploaded files are
cleaned up).

### View an uploaded image

`GET {{baseUrl}}{{photoUrl}}`

Example: `http://localhost:3000/uploads/1796407100061-c1e149e7-....png`

Expected `200` with an `image/*` content type.

You can also paste that URL into a browser.

### Delete a report

`DELETE {{baseUrl}}/api/reports/{{reportId}}`

Expected `200`:

```json
{
  "message": "Report deleted.",
  "_id": "6750f...",
  "reportId": "4f2c..."
}
```

This also deletes the report's uploaded files from `backend/uploads/`.

### Validation checks

- `POST /api/reports` with `{ "type": "storm", "latitude": 200 }` ->
  `400` with `error` and a non-empty `details` array.
- `GET /api/reports/not-a-valid-id` -> `400` with
  `{ "error": "Invalid report id." }`.

## 5. Confirm the data in MongoDB

You do not need to trust the HTTP response alone.

### Option A: `mongosh`

```powershell
mongosh "mongodb://127.0.0.1:27017/surakshya_sanchaya"
```

Then:

```javascript
db.reports.find().sort({ createdAt: -1 }).pretty()
db.reports.findOne({ _id: ObjectId("PASTE_THE_ID_FROM_POSTMAN") })
```

Check that:

- One document exists per created report.
- `createdAt` matches the value sent by the client.
- `updatedAt` changed after the PUT request.
- After uploading, `photoUrls` contains `/uploads/...` paths and no image
  binary data is stored in the document.

### Option B: MongoDB Compass

Connect to `mongodb://127.0.0.1:27017`, open the
`surakshya_sanchaya` database, then the `reports` collection.

### Option C: HTTP

`GET /api/reports` and `GET /api/reports/:id` read directly from MongoDB, so a
successful response after a restart is another confirmation.

## 6. Check the uploaded files on disk

Uploaded files are stored in `backend/uploads/`:

```powershell
Get-ChildItem D:\FYP\SurakshyaSanchaya\backend\uploads
```

After deleting the report, the referenced files should be gone.

## 7. How this maps to the Flutter app

- Flutter saves each photo locally and stores only its ID in `photoPaths`
  (native: `<appDocuments>/report_photos/<id>.jpg`; web: IndexedDB
  `surakshya_photos`).
- The backend stores those IDs plus its own `photoUrls` for uploaded files.
- The upload request uses the `photos` multipart field and returns URLs; it does
  not change the app's local `photoPaths`.
- Uploading the actual image bytes from inside the app is the remaining client
  wiring step. The API and Postman flow are ready for it.

## 8. What was verified

The full flow was executed against a real MongoDB instance
(`mongodb-memory-server`) with real HTTP requests and a real file upload:

```
SUMMARY: 20/20 passed
```

The importable collection itself was also executed end-to-end with Newman:

```
NEWMAN SUMMARY: 10 requests, 21 assertions, 0 failed, 0 failures
```

Covered: health, valid create, Mongo persistence, list, get by id, invalid id,
update, empty update rejection, upload with no file, multipart upload, file on
disk, `photoUrls` persistence, static image serving, delete with file cleanup,
report removal, and `404` after delete.

## 9. Authentication and Family Circle

Import `postman/AuthFamilyCircle.postman_collection.json` in addition to the
original collection. The original report/image collection is unchanged and does
not need a token.

### Variables

| Variable       | Set automatically by                  | Purpose                     |
| -------------- | ------------------------------------- | --------------------------- |
| `baseUrl`      | *(edit manually if needed)*           | API address                 |
| `userAEmail`   | **Register User A** pre-request       | Unique inviter email        |
| `userBEmail`   | **Register User B** pre-request       | Unique recipient email      |
| `userAId`      | **Register User A** / **Login User A**| Inviter user ID             |
| `userAAccess`  | Register / login / refresh requests   | Inviter access token        |
| `userARefresh` | Register / login / refresh requests   | Inviter refresh token       |
| `userBAccess`  | **Register User B**                   | Recipient access token      |
| `invitationId` | **Send Invitation by Email**          | Invitation to accept/reject |
| `code`         | **Send Invitation by Phone**          | Code for unregistered user  |
| `invitePhone`  | **Send Invitation by Phone**          | Phone for later registration|

Run the new collection's folders top to bottom:

1. **Auth**
   - Register User A — stores ID and tokens.
   - Register Duplicate — expects `409`.
   - Login User A — stores fresh tokens.
   - Get Current User — shows `familyCircleCompleted: false`.
   - Refresh Access Token — rotates tokens and stores the new pair.
   - Reuse Old Refresh Token — expects `401`.
   - Logout — revokes the current refresh session.
   - Refresh After Logout — expects `401`.
   - Login User A Again — restores tokens for later requests.
2. **Family Circle**
   - Register User B.
   - Send Invitation by Email — stores `invitationId`.
   - Duplicate Invitation and Self Invitation — expect `409` and `400`.
   - Pending/Received Invitations — confirm visibility.
   - Accept Invitation — as User B; sets both users' statuses to `true`.
   - Recipient Circle After Accept and Recipient Setup Status After Accept —
     confirm User B has User A as an emergency contact.
   - Get Family Circle and Get Setup Status — confirm User A also has one contact.
   - Register User C, Send Invitation to C, Reject Invitation — as User C.
     Rejection creates no membership for either user.
   - Remove Member — removes User B from both circles; both statuses become
     `false` until another contact is accepted.
   - Recipient Circle After Remove — confirms User A is gone from User B's circle.
   - Send Invitation by Phone — stores `code` for an unregistered number.
   - Register User D with that phone and Accept by Code.
   - Code Recipient Circle After Accept — confirms reciprocal membership for D.
   - Cancel Invitation — optional cleanup.
3. **Reports With Auth**
   - Create Authenticated Report — response includes `userId`.
   - Other User Cannot Update — expects `403`.
   - Owner Updates and Deletes — expects `200`.

### Example: register

`POST {{baseUrl}}/api/auth/register`

```json
{
  "fullName": "Aarav Sharma",
  "email": "{{userAEmail}}",
  "password": "Password123!",
  "confirmPassword": "Password123!"
}
```

Expected `201` with `user`, `accessToken`, `refreshToken` and `expiresIn`.
`role` is always `user`; `confirmPassword` is never returned.

### Example: send invitation

`POST {{baseUrl}}/api/family-circle/invitations`

Header: `Authorization: Bearer {{userAAccess}}`

```json
{ "email": "{{userBEmail}}" }
```

Expected `201` with the `invitation` object. Use `phone` instead of `email` for
a registered user found by phone; for an unregistered number the response also
contains `code`.

### Example: accept by code

`POST {{baseUrl}}/api/family-circle/invitations/accept`

Header: `Authorization: Bearer {{userDAccess}}`

```json
{ "code": "{{code}}" }
```

Expected `200`; the inviter now has one accepted emergency contact.

### Example: protected route without a token

`GET {{baseUrl}}/api/auth/me` with no Authorization header returns `401` with

```json
{ "error": "Authentication required." }
```

### Authentication changes for the original report collection

The original collection still works unchanged. When you optionally add an
`Authorization: Bearer {{userAAccess}}` header to `POST /api/reports`, the
stored report gains a `userId`. To update, upload images for, or delete that
report you must use the same user's access token; otherwise the API returns
`401` (no token) or `403` (different user). Anonymous reports keep the old
behaviour.

## 10. Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| `ECONNREFUSED` | Backend is not running, or `baseUrl`/port is wrong. |
| `MONGODB_URI is required` | `.env` is missing or `MONGODB_URI` is not set. |
| Mongo connection error | MongoDB is not running, or the URI/port is wrong. |
| `400 Invalid report id.` | `{{reportId}}` is empty; run **Create Report** first. |
| Upload returns `No images uploaded` | No file selected under the `photos` key. |
| Upload returns `Unsupported image type` | Use JPEG, PNG or WebP. |
| File > 10 MB rejected | Each image must be 10 MB or smaller. |
| More than 10 files rejected | Send at most 10 files per upload. |
| `JWT_ACCESS_SECRET must be set...` | Add the secrets from `.env.example` to `.env` and restart. |
| `401 Invalid access token.` | Use a current access token; refresh it with `/api/auth/refresh`. |
| `401 Invalid or expired refresh token.` | The refresh session was used, expired or revoked; log in again. |
| `429 Too many authentication attempts` | Wait for the rate-limit window or raise `AUTH_RATE_LIMIT_MAX` in `.env`. |
| `403 You do not own this report.` | Use the token of the user who created that report. |

CORS does not apply to Postman. It only affects the Flutter web app in Chrome.
