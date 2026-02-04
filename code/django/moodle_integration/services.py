import requests
import logging
from django.conf import settings

logger = logging.getLogger(__name__)

MOODLE_BASE_URL = settings.MOODLE_BASE_URL
MOODLE_TOKEN = settings.MOODLE_TOKEN

def get_user_by_id(user_id: int) -> list[dict]:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_user_get_users_by_field",
        "field" : "id",
        "values[0]": user_id,
        "moodlewsrestformat": "json",
    }
    logger.debug("Fetching user from Moodle: %s with params: %s", url, params)
    try:
        resp = requests.get(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Response for user: %s", data)
        if isinstance(data, list):
            return data
        elif isinstance(data, dict):
            return [data]
    except requests.RequestException as e:
        logger.error("Failed to fetch user %s: %s", user_id, e)
        return []
    except ValueError as e:
        logger.error("Invalid JSON for user %s: %s", user_id, e)
        return []


def get_courses() -> list[dict]:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_course_get_courses",
        "moodlewsrestformat": "json",
    }
    logger.debug("Fetching courses from Moodle: %s with params: %s", url, params)
    try:
        resp = requests.get(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Courses response: %s", data)
        if isinstance(data, list):
            return data
        else:
            return []
    except requests.RequestException as e:
        logger.error("Failed to fetch courses: %s", e)
        return []
    except ValueError as e:
        logger.error("Invalid JSON in courses response: %s", e)
        return []


def get_users_courses(user_id: int) -> list[dict]:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_enrol_get_users_courses",
        "userid": user_id,
        "moodlewsrestformat": "json",
    }

    logger.debug(
        "Fetching enrolled courses for user_id %s with params: %s", user_id, params
    )

    try:
        resp = requests.post(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Courses response for user %s: %s", user_id, data)
        if isinstance(data, list):
            return data
        elif isinstance(data, dict):
            return [data]
        return []
    except requests.RequestException as e:
        logger.error("Failed to fetch courses for user %s: %s", user_id, e)
        return []
    except ValueError as e:
        logger.error("Invalid JSON in courses response for user %s: %s", user_id, e)
        return []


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
        if isinstance(data, dict) and data.get("courses"):
            raw_courses = data["courses"]
            courses_list = (
                raw_courses if isinstance(raw_courses, list) else [raw_courses]
            )

        if not courses_list:
            logger.info("No assignments found for course %s", course_id)
            return []

        course = courses_list[0]
        return course.get("assignments", [])
    except requests.RequestException as e:
        logger.error("Failed to fetch assignments for course %s: %s", course_id, e)
        return []
    except ValueError as e:
        logger.error(
            "Invalid JSON in assignments response for course %s: %s", course_id, e
        )
        return []


def get_users_courses_with_assignments(user_id: int) -> list[dict]:
    courses = get_users_courses(user_id=user_id)
    for course in courses:
        course_assignments = get_assignments(course_id=course["id"])
        course["assignments"] = course_assignments
    return courses

def get_course_groups(course_id: int) -> list[dict]:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_get_course_groups",
        "courseid": course_id,
        "moodlewsrestformat": "json",
    }
    logger.debug("Fetching groups for course %s: %s", course_id, params)
    try:
        resp = requests.get(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Groups response for course %s: %s", course_id, data)
        if isinstance(data, list):
            return data
        elif isinstance(data, dict):
            return [data]
        return []
    except requests.RequestException as e:
        logger.error("Failed to fetch groups for course %s: %s", course_id, e)
        return []
    except ValueError as e:
        logger.error("Invalid JSON in groups response for course %s: %s", course_id, e)
        return []
    
def get_group_members(course_id: int) -> list[dict]:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_get_group_members",
        "courseid": course_id,
        "moodlewsrestformat": "json",
    }
    logger.debug("Fetching group members %s: %s", course_id, params)
    try:
        resp = requests.get(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Groups response for course %s: %s", course_id, data)
        if isinstance(data, list):
            return data
        elif isinstance(data, dict):
            return [data]
    except requests.RequestException as e:
        logger.error("Failed to fetch groups for course %s: %s", course_id, e)
        return []
    except ValueError as e:
        logger.error("Invalid JSON in groups response for course %s: %s", course_id, e)
        return []
    

def add_group_members():
    #core_group_add_group_members 
    return []

def create_group():
    #core_group_create_groups 
    return []

def update_groups():
    #core_group_update_groups 
    return []

def delete_group_members():
    #core_group_delete_group_members 
    return []

def delete_groups():
    #core_group_delete_groups 
    return []

def get_course_groupings(course_id: int) -> list[dict]:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_get_course_groupings",
        "courseid": course_id,
        "moodlewsrestformat": "json",
    }
    logger.debug("Fetching grouping %s: %s", course_id, params)
    try:
        resp = requests.get(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Grouping response %s: %s", course_id, data)
        if isinstance(data, list):
            return data
        elif isinstance(data, dict):
            return [data]
    except requests.RequestException as e:
        logger.error("Failed to fetch grouping %s", course_id, exc_info=True)
        if e.response is not None:
            logger.error(
                "Moodle response status=%s body=%s",
                e.response.status_code,
                e.response.text,
            )
        return []
    except ValueError as e:
        logger.error("Invalid JSON in grouping response %s: %s", course_id, e)
        return []

def get_grouping(grouping_id: int) -> list[dict]:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_get_groupings",
        "groupingids[0]": grouping_id,
        "moodlewsrestformat": "json",
    }
    logger.debug("Fetching grouping %s: %s", grouping_id, params)
    try:
        resp = requests.get(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Grouping response %s: %s", grouping_id, data)
        if isinstance(data, list):
            return data
        elif isinstance(data, dict):
            return [data]
    except requests.RequestException as e:
        logger.error("Failed to fetch grouping %s", grouping_id, exc_info=True)
        if e.response is not None:
            logger.error(
                "Moodle response status=%s body=%s",
                e.response.status_code,
                e.response.text,
            )
        return []
    except ValueError as e:
        logger.error("Invalid JSON in grouping response %s: %s", grouping_id, e)
        return []