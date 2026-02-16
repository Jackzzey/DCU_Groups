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
    
def get_course_enrollment_count(course_id: int) -> int:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_enrol_get_enrolled_users",
        "courseid": course_id,
        "moodlewsrestformat": "json",
    }

    try:
        resp = requests.post(url, params=params, timeout=15)
        resp.raise_for_status()
        data = resp.json()

        if isinstance(data, list):
            return len(data)

        return 0

    except Exception as e:
        logger.error("Failed to fetch enrolled users: %s", e)
        return 0

def get_is_teacher(user_id: int, course_id: int) -> bool:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    capabilities = ["moodle/course:update", "moodle/course:managegroups"]
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_enrol_get_enrolled_users_with_capability",
        "capabilities": capabilities[0],
        "course_id": course_id,
        "moodlewsrestformat": "json",
    }
    try:
        resp = requests.post(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Capabilitys response for user %s: %s", user_id, data)
        
        for user in data:
            if user["id"] == user_id:
                return True
            
        return False
    except requests.RequestException as e:
        logger.error("Failed to capabilities courses for user %s: %s", user_id, e)
        return False
    except ValueError as e:
        logger.error("Invalid JSON in capabilities courses response for user %s: %s", user_id, e)
        return False

def get_enrolled_students(course_id: int) -> list[dict]:
    """
    Get all enrolled students in a course.
    Uses core_enrol_get_enrolled_users web service.
    Returns list of user dictionaries with id, firstname, lastname, email.
    """
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_enrol_get_enrolled_users",
        "courseid": course_id,
        "moodlewsrestformat": "json",
    }

    logger.debug("Fetching enrolled students for course %s", course_id)
    try:
        resp = requests.get(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Enrolled students response for course %s: %d users", course_id, len(data) if isinstance(data, list) else 0)
        if isinstance(data, list):
            return data
        elif isinstance(data, dict):
            return [data]
        return []
    except requests.RequestException as e:
        logger.error("Failed to fetch enrolled students for course %s: %s", course_id, e)
        return []
    except ValueError as e:
        logger.error("Invalid JSON in enrolled students response for course %s: %s", course_id, e)
        return []