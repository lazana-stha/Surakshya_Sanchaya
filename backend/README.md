# Surakshya Sanchaya Backend

Node.js + Express + MongoDB API for the Surakshya Sanchaya Flutter app.

This milestone provides full CRUD for emergency reports (`POST`, `GET`, `PUT`,
`DELETE`) and multipart image uploads. It does not handle authentication,
offline relay or push notifications.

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

Edit `.env` if your MongoDB runs elsewhere or you need a different port.

## Environment variables

| Variable      | Value in `.env.example`                              |
| ------------- | ---------------------------------------------------- |
| `PORT`        | `3000`                                               |
| `MONGODB_URI` | `mongodb://127.0.0.1:27017/surakshya_sanchaya`       |

## Endpoints

### `GET /api/health`

Returns `{ "status": "ok" }` when the server is running.

### `POST /api/reports`

Accepts one report with the same field names the Flutter app writes to Hive:

```json
{
  "type": "flood",
  "status": "safe",
  "name": "Reporter name",
  "description": "Optional details",
  "latitude": 27.7172,
  "longitude": 85.324,
  "photoPaths": ["1712345678901234_0"],
  "createdAt": "2026-01-01T12:00:00.000Z",
  "syncStatus": "pending",
  "reportId": "optional-client-id"
}
```

- `type` is one of `landslide`, `flood`, `earthquake`, `fire`.
- `status` is one of `safe`, `emergency`.
- `name` is required and limited to 60 characters.
- `description` is optional and limited to 500 characters.
- `latitude` / `longitude` may be `null`.
- `photoPaths` holds the device-local photo IDs created by the Flutter app.
- `reportId` is optional. When supplied it acts as an idempotency key, so
  repeating the same request updates that report instead of creating a copy.
  When omitted the server generates one.
- `photoUrls` is server-managed and filled only by the image upload endpoint.

Responses:

- `201` on success: the stored report, including `_id`, `reportId`, `createdAt`
  and the server-managed `updatedAt`.
- `400` on validation failure: `{ "error": "...", "details": ["..."] }`

### `GET /api/reports`

Returns all reports, newest first (`createdAt` descending).

### `GET /api/reports/:id`

Returns one report by its MongoDB `_id`.

- `400` when the id is not a valid MongoDB ObjectId.
- `404` when no report has that id.

### `PUT /api/reports/:id`

Updates any subset of the mutable fields: `type`, `status`, `name`,
`description`, `latitude`, `longitude`, `photoPaths`, `createdAt`,
`syncStatus`. `reportId` is immutable.

- `200` with the updated report.
- `400` for an invalid id or invalid fields, or an empty body.
- `404` when no report has that id.

### `POST /api/reports/:id/images`

Uploads one or more images for an existing report as `multipart/form-data`.
Put the files in the `photos` field (up to 10 files, 10 MB each; JPEG, PNG or
WebP).

- Files are written to `backend/uploads/`.
- Only their URLs (`/uploads/<filename>`) are stored in the report's
  `photoUrls` array in MongoDB — never the binary data.
- `201` with `{ "message": "Images uploaded.", "photoUrls": [...], "report": {...} }`.
- `400` when no file is supplied, the type is unsupported, or a limit is hit.
- `404` when no report has that id.

Uploaded files are served statically at `GET /uploads/<filename>`.

### `DELETE /api/reports/:id`

Deletes one report by its MongoDB `_id`, including its uploaded image files.

- `200` with `{ "message": "Report deleted.", "_id": "...", "reportId": "..." }`.
- `400` for an invalid id.
- `404` when no report has that id.

Every request is logged to the terminal as
`METHOD /path -> status (durationMs)`.

## Postman

Import `postman/SurakshyaSanchaya.postman_collection.json` and follow
`POSTMAN_GUIDE.md` for the full testing walkthrough.

## Connecting from Flutter

The app already reads its base URL from `lib/config/api_config.dart`. For a
physical phone, start the app with your computer's LAN address:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:3000
```
