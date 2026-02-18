import requests
import logging
from django.conf import settings

logger = logging.getLogger(__name__)

MOODLE_BASE_URL = settings.MOODLE_BASE_URL
MOODLE_TOKEN = settings.MOODLE_TOKEN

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

def get_or_create_grouping(course_id: int, name: str) -> int | None:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    get_params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_get_course_groupings",
        "moodlewsrestformat": "json",
        "courseid": course_id
    }
    
    try:
        resp = requests.get(url, params=get_params, timeout=10)
        groupings = resp.json()
        
        if isinstance(groupings, list):
            for g in groupings:
                if g['name'] == name:
                    logger.info("Grouping '%s' already exists (ID: %s)", name, g['id'])
                    return g['id']
                    
    except Exception as e:
        logger.error("Error checking existing groupings: %s", e)

    return create_grouping(course_id, name)

def create_grouping(course_id: int, name: str, description: str = "") -> int | None:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_create_groupings",
        "moodlewsrestformat": "json",

        "groupings[0][courseid]": course_id,
        "groupings[0][name]": name,
        "groupings[0][description]": description,
        "groupings[0][descriptionformat]": 1,
        "groupings[0][idnumber]": "",
    }


    logger.debug("Create grouping %s in course %s", name, course_id)
    try:
        resp = requests.post(url, data=params, timeout=10)
        resp.raise_for_status()
        data = resp.json()
        logger.debug("Creating Grouping response %s", data)
        
        if isinstance(data, dict) and "exception" in data:
            logger.error("Moodle Error: %s", data.get("message"))
            return None
        return data[0]["id"]
    except (requests.RequestException, KeyError, IndexError, ValueError) as e:
        logger.error("Failed to create grouping: %s", e)
        return None
    
def assign_group_to_grouping(grouping_id: int, group_id: int) -> bool:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"

    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_assign_grouping",
        "moodlewsrestformat": "json",

        "assignments[0][groupingid]": grouping_id,
        "assignments[0][groupid]": group_id,
    }

    try:
        resp = requests.post(url, data=params, timeout=10)
        resp.raise_for_status()
        return resp.json() == []

    except (requests.RequestException, ValueError) as e:
        logger.error("Failed to assign group to grouping: %s", e)
        return False
    

def update_assignment_grouping(cmid: int, grouping_id: int, group_mode: int = 1) -> dict:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"
    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "local_redirector_update_assign_grouping",
        "moodlewsrestformat": "json",
    }
    data = {
        "cmid": cmid,
        "groupingid": grouping_id,
        "groupmode": group_mode,
    }
    
    logger.debug("Updating Moodle assignment grouping: %s with data: %s", url, data)
    try:
        resp = requests.post(url, params=params, data=data, timeout=10)
        resp.raise_for_status()
        result = resp.json()
        
        if isinstance(result, dict) and result.get("exception"):
            logger.error("Moodle API Exception: %s", result.get("message"))
            return {"status": False, "error": result.get("message")}
            
        return result
    except requests.RequestException as e:
        logger.error("Failed to update grouping for CMID %s: %s", cmid, e)
        return {"status": False, "error": str(e)}
    

def delete_grouping(grouping_id: int) -> bool:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"

    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_delete_groupings",
        "moodlewsrestformat": "json",
        "groupingids[0]": grouping_id,
    }

    try:
        resp = requests.post(url, data=params, timeout=10)
        resp.raise_for_status()
        return resp.json() == []

    except (requests.RequestException, ValueError) as e:
        logger.error("Failed to delete grouping: %s", e)
        return False

def remove_group_from_grouping(grouping_id: int, group_id: int) -> bool:
    url = f"{MOODLE_BASE_URL}/webservice/rest/server.php"

    params = {
        "wstoken": MOODLE_TOKEN,
        "wsfunction": "core_group_unassign_grouping",
        "moodlewsrestformat": "json",

        "unassignments[0][groupingid]": grouping_id,
        "unassignments[0][groupid]": group_id,
    }

    try:
        resp = requests.post(url, data=params, timeout=10)
        resp.raise_for_status()
        return resp.json() == []

    except (requests.RequestException, ValueError) as e:
        logger.error("Failed to unassign group from grouping: %s", e)
        return False