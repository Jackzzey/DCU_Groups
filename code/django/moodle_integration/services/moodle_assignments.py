import requests
import logging
from django.conf import settings
from .moodle_user_and_courses import get_users_courses

logger = logging.getLogger(__name__)

MOODLE_BASE_URL = settings.MOODLE_BASE_URL
MOODLE_TOKEN = settings.MOODLE_TOKEN


def get_assignments(course_id: int) -> list[dict]:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "mod_assign_get_assignments",
        "courseids[0]": course_id,
        "includenotenrolledcourses": 1,
        "moodlewsrestformat": "json",
    }
    logger.debug("Fetching assignments for course %s: %s", course_id, params)
    try:
        resp = requests.get(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Assignments response for course %s: %s", course_id, data)

        courses_list = []
        if isinstance(data, dict):
            raw_courses = data.get("courses")
            if raw_courses:
                if isinstance(raw_courses, list):
                    courses_list = raw_courses
                elif isinstance(raw_courses, dict):
                    courses_list = [raw_courses]

        if not courses_list:
            logger.info("No assignments found for course %s", course_id)
            return []

        course = courses_list[0] or {}
        assignments = course.get("assignments")
        if not assignments or not isinstance(assignments, list):
            return []

        return assignments
    except requests.RequestException as e:
        logger.error("Failed to fetch assignments for course %s: %s", course_id, e)
        return []
    except ValueError as e:
        logger.error(
            "Invalid JSON in assignments response for course %s: %s", course_id, e
        )
        return []


def get_users_courses_with_assignments(user_id: int) -> list[dict]:
    courses = get_users_courses(user_id=user_id) or []
    result = []
    for course in courses:
        if not course or not isinstance(course, dict):
            continue

        course_id = course.get("id")
        if not course_id:
            continue

        course_assignments = get_assignments(course_id=course_id)
        course["assignments"] = course_assignments or []
        result.append(course)
    return result
