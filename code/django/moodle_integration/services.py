import requests
from django.conf import settings

MOODLE_BASE_URL = settings.MOODLE_BASE_URL
MOODLE_TOKEN = settings.MOODLE_TOKEN  # from .env


def get_courses() -> list[dict]:
    """Fetch all Moodle courses."""
    resp = requests.get(
        f"{MOODLE_BASE_URL}/webservice/rest/server.php",
        params={
            "wstoken": MOODLE_TOKEN,
            "wsfunction": "core_course_get_courses",
            "moodlewsrestformat": "json",
        },
    )
    resp.raise_for_status()
    data = resp.json()
    if isinstance(data, list):
        return data
    elif isinstance(data, dict):
        return [data]
    return []


def get_assignments(course_id: int) -> list[dict]:
    """Fetch assignments for a specific course."""
    resp = requests.get(
        f"{MOODLE_BASE_URL}/webservice/rest/server.php",
        params={
            "wstoken": MOODLE_TOKEN,
            "wsfunction": "mod_assign_get_assignments",
            "courseids[0]": course_id,
            "moodlewsrestformat": "json",
        },
    )
    resp.raise_for_status()
    data = resp.json()

    courses_list = []
    if isinstance(data, dict) and data.get("courses"):
        raw_courses = data["courses"]
        courses_list = raw_courses if isinstance(raw_courses, list) else [raw_courses]

    if not courses_list:
        return []

    course = courses_list[0]
    return course.get("assignments", [])


def get_course_groups(course_id: int) -> list[dict]:
    """Fetch groups for a specific course."""
    resp = requests.get(
        f"{MOODLE_BASE_URL}/webservice/rest/server.php",
        params={
            "wstoken": MOODLE_TOKEN,
            "wsfunction": "core_group_get_course_groups",
            "courseid": course_id,
            "moodlewsrestformat": "json",
        },
    )
    resp.raise_for_status()
    data = resp.json()

    if isinstance(data, list):
        return data
    elif isinstance(data, dict):
        return [data]
    return []
