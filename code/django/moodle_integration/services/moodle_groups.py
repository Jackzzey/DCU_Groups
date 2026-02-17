import requests
import logging
from django.conf import settings

logger = logging.getLogger(__name__)

MOODLE_BASE_URL = settings.MOODLE_BASE_URL
MOODLE_TOKEN = settings.MOODLE_TOKEN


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

def get_user_course_groups(course_id: int, user_id: int) -> list[dict]:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_get_course_user_groups",
        "courseid": course_id,
        "userid": user_id,
        "moodlewsrestformat": "json",
    }
    try:
        resp = requests.get(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Groups response for users course %s: %s", course_id, data)
        if isinstance(data, list):
            return data
        elif isinstance(data, dict):
            return [data]
        return []
    except requests.RequestException as e:
        logger.error("Failed to fetch groups for users course %s: %s", course_id, e)
        return []
    except ValueError as e:
        logger.error("Invalid JSON in groups response for users course %s: %s", course_id, e)
        return []

def get_group_members(group_id: int) -> list[dict]:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_get_group_members",
        "groupids[0]": group_id,
        "moodlewsrestformat": "json",
    }
    logger.debug("Fetching group members %s: %s", group_id, params)
    try:
        resp = requests.get(url, params=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Groups response for course %s: %s", group_id, data)
        if isinstance(data, list):
            return data
        elif isinstance(data, dict):
            return [data]
    except requests.RequestException as e:
        logger.error("Failed to fetch groups for course %s: %s", group_id, e)
        return []
    except ValueError as e:
        logger.error("Invalid JSON in groups response for course %s: %s", group_id, e)
        return []
    
def get_course_groups_with_members(course_id: int) -> list[dict]:
    groups = get_course_groups(course_id)
    for group in groups:
        group_id = group.get("id")
        if group_id:
            members = get_group_members(group_id)
            group["members"] = members
        else:
            group["members"] = []
    return groups

def add_group_members(group_id: int, user_ids: list[int]) -> bool:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_add_group_members",
        "moodlewsrestformat": "json",
    }
    
    for i, user_id in enumerate(user_ids):
        params[f"members[{i}][groupid]"] = group_id
        params[f"members[{i}][userid]"] = user_id

    
    
    logger.debug("Adding group %s to group %s", user_id, group_id)
    try:
        resp = requests.post(url, data=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Adding Group members response %s", data)

        return True
    except requests.RequestException as e:
        logger.error("Failed to add group members: %s", e)
        return False
    except ValueError as e:
        logger.error("Invalid JSON in groups %s: %s", user_id, e)
        return False
    
def create_group(course_id: int, group_name: str, description: str = "") -> int | None:
    #core_group_create_groups
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_create_groups",
        "moodlewsrestformat": "json",

        "groups[0][courseid]": course_id,
        "groups[0][name]": group_name,
        "groups[0][description]": description,
        "groups[0][descriptionformat]": 1,
    }
    
    
    logger.debug("Create group %s in course %s", group_name, course_id)
    try:
        resp = requests.post(url, data=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Creating Grouping response %s", data)
        
        return data[0]["id"]
    except (requests.RequestException, KeyError, IndexError, ValueError) as e:
        logger.error("Failed to create group: %s", e)
        return None
    
def delete_group_members(group_id: int, user_ids: list[int]) -> bool:
    #core_group_delete_group_members 
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"

    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_delete_group_members",
        "moodlewsrestformat": "json",
    }
    for i, user_id in enumerate(user_ids):
        params[f"members[{i}][groupid]"] = group_id
        params[f"members[{i}][userid]"] = user_id


    try:
        resp = requests.post(url, data=params, timeout=10)
        resp.raise_for_status()
        return resp.json() == []

    except (requests.RequestException, ValueError) as e:
        logger.error("Failed to remove group members: %s", e)
        return False
    
def delete_groups(group_id: int) -> bool:
    #core_group_delete_groups
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"

    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_delete_groups",
        "moodlewsrestformat": "json",
        "groupids[0]": group_id,
    }

    try:
        resp = requests.post(url, data=params, timeout=10)
        resp.raise_for_status()
        return resp.json() == []

    except (requests.RequestException, ValueError) as e:
        logger.error("Failed to delete group: %s", e)
        return False