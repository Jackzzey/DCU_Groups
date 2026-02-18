import requests
import logging
from django.conf import settings
from .moodle_user_and_courses import get_users_courses
from .moodle_groups import *
from .moodle_groupings import get_grouping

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

def get_assignment(course_id, assignment_id):
    assignments = get_assignments(course_id=course_id)
    assignment_id = int(assignment_id)

    logger.debug(f"Assignments for course {course_id}: {assignments}")
    for assignment in assignments:
        if assignment["id"] == assignment_id:
            return assignment
    raise ValueError("Assignment not found")

def get_assignment_groups(course_id, assignment_id, user_id, is_teacher=True):
    assignment = get_assignment(course_id=course_id, assignment_id=assignment_id)
    groupmode = assignment.get("groupmode", 0)
    groupingid = assignment.get("groupingid", 0)

    logger.debug(f"Assignment: {assignment}")
    logger.debug(f"groupmode: {groupmode}, groupingid: {groupingid}")
    if groupingid:
        groups = get_grouping(groupingid)
        if isinstance(groups, dict) and "groups" in groups:
            groups_list = groups["groups"]
        else:
            groups_list = groups or []
        for group in groups_list:
            group_id = group.get("id")
            group["members"] = get_group_members(group_id) if group_id else []
    else:
        groups_list = get_course_groups_with_members(course_id)

    logger.debug(f"Groups with members for assignment {assignment_id}: {groups_list}")
    if not is_teacher:
        return groups_list
    user_groups = get_user_course_groups(course_id, user_id)
    if not user_groups or any(
        "exception" in g for g in (user_groups if isinstance(user_groups, list) else [user_groups])
    ):
        logger.warning("Failed to fetch user groups for Moodle user %s: %s", user_id, user_groups)
        return []
    if isinstance(user_groups, dict):
        user_groups_list = user_groups.get("groups", [])
    else:
        user_groups_list = user_groups
    user_group_ids = {g["id"] for g in user_groups_list if "id" in g}
    return [g for g in groups_list if g.get("id") in user_group_ids]
