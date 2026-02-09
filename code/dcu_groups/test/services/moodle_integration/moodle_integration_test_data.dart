import 'dart:math';
import 'package:dcu_groups/services/db/models/user.dart' as user_model;

// --- Basic Utilities ---

String randomStr(int len) => String.fromCharCodes(
  Iterable.generate(len, (_) => 97 + Random().nextInt(26)),
);

int randomId() => Random().nextInt(9999) + 100;

const String mockToken = "fake-token-123-xyz";

Map<String, dynamic> createTicketSuccessResponse() => {
  "status": "success",
  "user": {
    "id": "${randomId()}",
    "username": randomStr(6),
    "email": "${randomStr(5)}@mail.dcu.ie",
    "fullname": "${randomStr(5)} ${randomStr(7)}",
  },
};

Map<String, dynamic> createCurrentUserResponse() => {
  "status": "success",
  "user": {
    "id": "${randomId()}",
    "username": "user_${randomStr(4)}",
    "email": "test_${randomStr(3)}@dcu.ie",
    "fullname": "Random User",
  },
};

user_model.AcademicProfile createMockAcademicProfile() =>
    user_model.AcademicProfile(
      moodleId: null,
      degree: "Faculty of ${randomStr(8)}",
      year: Random().nextInt(4) + 1,
      courses: [
        user_model.Course(
          code: randomStr(6).toUpperCase(),
          name: "Subject ${randomStr(4)}",
          semester: "S202${Random().nextInt(9)}",
        ),
      ],
    );

Map<String, dynamic> createMoodleUserData({required dynamic id}) => {
  "status": "success",
  "user": {"id": id, "username": randomStr(6)},
};

Map<String, dynamic> createPatchSuccessResponse(int moodleId) => {
  "status": "success",
  "academic_profile": {"moodle_id": moodleId},
};

Map<String, dynamic> createMockCourseData(int id) => {
  "id": id,
  "fullname": "Course ${randomStr(4)}",
  "shortname": "${randomStr(3).toUpperCase()}-${randomId()}",
};

List<Map<String, dynamic>> createMockCoursesList(int count) {
  return List.generate(count, (_) => createMockCourseData(randomId()));
}

List<Map<String, dynamic>> createCoursesSuccessResponse() =>
    createMockCoursesList(3);

Map<String, dynamic> createMockAssignmentData({int? courseId}) => {
  "id": randomId(),
  "cmid": randomId(),
  "course": courseId ?? randomId(),
  "name": "Assignment ${randomStr(5)}",
  "nosubmissions": 0,
  "submissiondrafts": 0,
  "sendnotifications": 0,
  "sendlatenotifications": 0,
  "sendstudentnotifications": 1,
  "duedate":
      DateTime.now().add(const Duration(days: 7)).millisecondsSinceEpoch ~/
      1000,
  "allowsubmissionsfromdate": DateTime.now().millisecondsSinceEpoch ~/ 1000,
  "grade": 100,
  "timemodified": DateTime.now().millisecondsSinceEpoch ~/ 1000,
  "completionsubmit": 1,
  "teamsubmission": 1,
  "configs": [
    {
      "plugin": "file",
      "subtype": "assignsubmission",
      "name": "enabled",
      "value": "1",
    },
    {
      "plugin": "comments",
      "subtype": "assignsubmission",
      "name": "enabled",
      "value": "1",
    },
  ],
  "intro": "",
};

List<Map<String, dynamic>> createRealAssignmentListResponse({
  int count = 1,
  int? courseId,
}) {
  return List.generate(
    count,
    (_) => createMockAssignmentData(courseId: courseId),
  );
}

Map<String, dynamic> createCourseWithAssignmentsResponse(int courseId) => {
  "id": courseId,
  "fullname": "Course ${randomStr(4)}",
  "assignments": createRealAssignmentListResponse(count: 3, courseId: courseId),
};

List<Map<String, dynamic>> createMockActivitiesList(int count) {
  return List.generate(count, (index) => {
    ...createMockAssignmentData(),
    "type": index % 2 == 0 ? "assign" : "quiz",
    "course_name": "Course ${randomStr(3)}",
  });
}