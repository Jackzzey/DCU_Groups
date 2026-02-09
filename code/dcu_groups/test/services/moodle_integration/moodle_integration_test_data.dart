const Map<String, dynamic> ticketVerificationSuccess = {
  "status": "success",
  "user": {
    "id": "2",
    "username": "john",
    "email": "man.john@mail.dcu.ie",
    "fullname": "John Man",
  },
};

const Map<String, dynamic> ticketVerificationError = {
  "error": "Invalid or expired auth ticket",
};

const Map<String, dynamic> loginRequiredResponse = {"login_required": true};

const Map<String, dynamic> currentUserResponse = {
  "status": "success",
  "user": {
    "id": "3",
    "username": "otheruser",
    "email": "other@dcu.ie",
    "fullname": "Other User",
  },
};

const Map<String, dynamic> numericIdResponse = {
  "status": "success",
  "user": {
    "id": 123,
    "username": "numericuser",
    "email": "numeric@dcu.ie",
    "fullname": "Numeric User",
  },
};

const Map<String, dynamic> emptyUserResponse = {
  "status": "success",
  "user": null,
};

const Map<String, dynamic> malformedResponse = {
  "user": {"id": "2"},
};

const Map<String, dynamic> differentErrorFormat = {
  "status": "error",
  "message": "Ticket validation failed",
};

// Test data for syncUserWithMoodle
const Map<String, dynamic> serverUserJson = {
  "id": 1,
  "firebase_uid": "firebase-uid-123",
  "email": "ryan.mcgoldrick6@mail.dcu.ie",
  "username": "revtrov",
  "display_name": "Ryan McGoldrick",
  "academic_profile": {
    "moodle_id": null,
    "course": null,
    "year": null,
    "student_id": null,
  },
  "created_at": "2024-01-01T00:00:00Z",
  "updated_at": "2024-01-01T00:00:00Z",
};

const Map<String, dynamic> serverUserWithMoodleIdJson = {
  "id": 1,
  "firebase_uid": "firebase-uid-123",
  "email": "ryan.mcgoldrick6@mail.dcu.ie",
  "username": "revtrov",
  "display_name": "Ryan McGoldrick",
  "academic_profile": {
    "moodle_id": 2,
    "course": "Computer Science",
    "year": 3,
    "student_id": "12345678",
  },
  "created_at": "2024-01-01T00:00:00Z",
  "updated_at": "2024-01-01T00:00:00Z",
};

const Map<String, dynamic> moodleDataWithIntId = {
  "status": "success",
  "user": {
    "id": 2,
    "username": "revtrov",
    "email": "ryan.mcgoldrick6@mail.dcu.ie",
    "fullname": "Ryan McGoldrick",
  },
};

const Map<String, dynamic> moodleDataWithStringId = {
  "status": "success",
  "user": {
    "id": "2",
    "username": "revtrov",
    "email": "ryan.mcgoldrick6@mail.dcu.ie",
    "fullname": "Ryan McGoldrick",
  },
};

const Map<String, dynamic> moodleDataWithDoubleId = {
  "status": "success",
  "user": {
    "id": 2.0,
    "username": "revtrov",
    "email": "ryan.mcgoldrick6@mail.dcu.ie",
    "fullname": "Ryan McGoldrick",
  },
};

const Map<String, dynamic> moodleDataWithoutId = {
  "status": "success",
  "user": {
    "username": "revtrov",
    "email": "ryan.mcgoldrick6@mail.dcu.ie",
    "fullname": "Ryan McGoldrick",
  },
};

const Map<String, dynamic> moodleDataWithoutUser = {
  "status": "success",
  "other": "data",
};

const Map<String, dynamic> moodleDataWithInvalidId = {
  "status": "success",
  "user": {
    "id": "not-a-number",
    "username": "revtrov",
    "email": "ryan.mcgoldrick6@mail.dcu.ie",
    "fullname": "Ryan McGoldrick",
  },
};

const Map<String, dynamic> patchSuccessResponse = {
  "id": 1,
  "firebase_uid": "firebase-uid-123",
  "email": "ryan.mcgoldrick6@mail.dcu.ie",
  "username": "revtrov",
  "display_name": "Ryan McGoldrick",
  "academic_profile": {
    "moodle_id": 2,
    "course": null,
    "year": null,
    "student_id": null,
  },
};

const Map<String, dynamic> patchErrorResponse = {
  "error": "Failed to update user",
  "detail": "Invalid data provided",
};
