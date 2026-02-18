import logging
from django.db import transaction
from django.utils import timezone
from django_app.models import (
    Group,
    Grouping,
    GroupingSettings,
    Membership,
    GroupChat,
    User,
)
from moodle_integration.services import moodle_groupings
from moodle_integration.services import moodle_groups
from moodle_integration.services.moodle_assignments import get_assignment


logger = logging.getLogger(__name__)


def auto_generate_django_groups(grouping_id: int, course_id: int) -> dict:
    try:
        with transaction.atomic():
            grouping = Grouping.objects.select_related('settings').get(id=grouping_id)
            
            if not hasattr(grouping, 'settings'):
                return {
                    'success': False,
                    'error': 'Grouping settings not found'
                }
            
            settings = grouping.settings
            
            existing_groups = grouping.groups.all()
            if existing_groups.exists():
                return {
                    'success': True,
                    'groups_created': 0,
                    'groups': [],
                    'message': 'Groups already exist for this grouping'
                }
            
            groups_created = []
            num_groups = 10
            
            for i in range(1, num_groups + 1):
                group = Group.objects.create(
                    name=f"Group {i}",
                    type=Group.TYPE_ACADEMIC,
                    member_limit=settings.max_group_size,
                    moodle_grouping_id=grouping.id,
                )
                
                GroupChat.objects.create(group=group)
                
                grouping.groups.add(group)
                
                groups_created.append({
                    'id': group.id,
                    'name': group.name,
                    'member_limit': group.member_limit,
                })
            
            grouping.is_initialized = True
            grouping.initialized_at = timezone.now()
            grouping.course_id = course_id
            grouping.save()
            
            return {
                'success': True,
                'groups_created': len(groups_created),
                'groups': groups_created,
                'message': f'Successfully created {len(groups_created)} groups'
            }
            
    except Grouping.DoesNotExist:
        return {
            'success': False,
            'error': 'Grouping not found'
        }
    except Exception as e:
        logger.error(f"Error auto-generating groups: {e}", exc_info=True)
        return {
            'success': False,
            'error': str(e)
        }


def initialize_grouping_with_empty_groups(
    grouping_id: int,
    course_id: int,
    assignment_id: int,
    grouping_name: str = None
) -> dict:
    try:
        with transaction.atomic():
            grouping = Grouping.objects.select_related('settings').get(id=grouping_id)
            
            if not hasattr(grouping, 'settings'):
                return {
                    'success': False,
                    'error': 'Grouping settings not found'
                }
            
            if grouping.moodle_id:
                return {
                    'success': False,
                    'error': 'Grouping already initialized on Moodle'
                }
            
            name = grouping_name or f"Assignment {assignment_id} Groups"
            
            moodle_grouping_id = moodle_groupings.get_or_create_grouping(
                course_id=course_id,
                name=name,
            )

            if not moodle_grouping_id:
                return {
                    'success': False,
                    'error': 'Failed to get or create grouping on Moodle'
                }
            
            grouping.moodle_id = moodle_grouping_id
            grouping.is_initialized = True
            grouping.initialized_at = timezone.now()
            grouping.save()

            try:
                assignment_data = get_assignment(
                    course_id=course_id, assignment_id=assignment_id
                )
                cmid = assignment_data.get('cmid', assignment_id)
            except Exception as exc:
                logger.warning(
                    f"Could not fetch cmid for assignment {assignment_id}: {exc}. Falling back."
                )
                cmid = assignment_id

            update_result = moodle_groupings.update_assignment_grouping(
                cmid=cmid,
                grouping_id=moodle_grouping_id,
                group_mode=1
            )
            if isinstance(update_result, dict) and not update_result.get('status', True):
                logger.warning(
                    f"update_assignment_grouping failure for cmid={cmid}: {update_result}"
                )
            
            groups_created = []
            for group in grouping.groups.all():
                moodle_group_id = moodle_groups.create_group(
                    course_id=course_id,
                    group_name=group.name,
                    description=f"Group for assignment {assignment_id}"
                )
                
                if moodle_group_id:
                    group.moodle_id = moodle_group_id
                    group.save()
                    
                    moodle_groupings.assign_group_to_grouping(
                        grouping_id=moodle_grouping_id,
                        group_id=moodle_group_id
                    )
                    
                    groups_created.append({
                        'id': group.id,
                        'name': group.name,
                        'moodle_id': moodle_group_id
                    })
            
            return {
                'success': True,
                'grouping_id': grouping.id,
                'moodle_grouping_id': moodle_grouping_id,
                'groups_created': len(groups_created),
                'groups': groups_created
            }
            
    except Grouping.DoesNotExist:
        return {
            'success': False,
            'error': 'Grouping not found'
        }
    except Exception as e:
        logger.error(f"Error initializing grouping: {e}", exc_info=True)
        return {
            'success': False,
            'error': str(e)
        }


def find_best_group_for_user(
    user_id: str,
    grouping_id: int,
    algorithm: str = 'simple',
    exclude_group_id: int = None
) -> dict:
    try:
        grouping = Grouping.objects.select_related('settings').get(id=grouping_id)
        if not hasattr(grouping, 'settings'):
            return {
                'success': False,
                'error': 'Grouping settings not found'
            }
        settings = grouping.settings
        available_groups = []
        for group in grouping.groups.all():
            if exclude_group_id and group.id == exclude_group_id:
                continue

            member_count = group.memberships.count() + group.moodle_member_count

            if member_count < settings.max_group_size:
                available_groups.append({
                    'group': group,
                    'member_count': member_count,
                    'capacity': settings.max_group_size - member_count
                })
        
        if not available_groups:
            return {
                'success': False,
                'error': 'No available groups with capacity'
            }
        
        if algorithm == 'random':
            import random
            best_group = random.choice(available_groups)['group']
            return {
                'success': True,
                'group_id': best_group.id,
                'reason': 'Randomly assigned',
                'score': None
            }
        
        if settings.late_joiner_policy == GroupingSettings.LateJoinerChoices.FILL_GAPS:
            available_groups.sort(key=lambda x: x['member_count'], reverse=True)
        else:
            available_groups.sort(key=lambda x: x['member_count'])
        
        best_group = available_groups[0]['group']
        
        return {
            'success': True,
            'group_id': best_group.id,
            'reason': f"Selected based on {settings.late_joiner_policy} policy",
            'score': available_groups[0]['member_count']
        }
        
    except Grouping.DoesNotExist:
        return {
            'success': False,
            'error': 'Grouping not found'
        }
    except Exception as e:
        logger.error(f"Error finding best group: {e}", exc_info=True)
        return {
            'success': False,
            'error': str(e)
        }


def assign_user_to_group(user, group, grouping, remove_existing=False) -> dict:
    try:
        logger.info(f"[assign_user_to_group] Starting - User: {user.firebase_uid}, Group: {group.id} ({group.name}), Remove Existing: {remove_existing}")
        
        with transaction.atomic():
            if Membership.objects.filter(user=user, group=group).exists():
                logger.warning(f"[assign_user_to_group] User {user.firebase_uid} already in group {group.id}")
                return {
                    'success': False,
                    'error': 'User already in this group'
                }
            
            existing_membership = Membership.objects.filter(
                user=user,
                group__in=grouping.groups.all()
            ).first()
            
            if existing_membership:
                logger.info(f"[assign_user_to_group] Found existing membership in group {existing_membership.group.id} ({existing_membership.group.name})")
                if remove_existing:
                    old_group_name = existing_membership.group.name
                    old_group_id = existing_membership.group.id
                    existing_membership.delete()
                    logger.info(f"[assign_user_to_group] Removed user {user.firebase_uid} from group {old_group_id} ({old_group_name})")
                else:
                    logger.warning(f"[assign_user_to_group] User already in group and remove_existing=False")
                    return {
                        'success': False,
                        'error': f'User already in group: {existing_membership.group.name}',
                        'existing_group_id': existing_membership.group.id,
                        'existing_group_name': existing_membership.group.name
                    }
            
            settings = grouping.settings if hasattr(grouping, 'settings') else None
            if settings:
                member_count = group.memberships.count() + group.moodle_member_count
                logger.info(f"[assign_user_to_group] Group {group.id} has {member_count}/{settings.max_group_size} members (incl. {group.moodle_member_count} Moodle-only)")
                if member_count >= settings.max_group_size:
                    logger.warning(f"[assign_user_to_group] Group {group.id} is full")
                    return {
                        'success': False,
                        'error': 'Group is full'
                    }
            
            logger.info(f"[assign_user_to_group] Creating membership for user {user.firebase_uid} in group {group.id}")
            membership = Membership.objects.create(
                user=user,
                group=group,
                role=Membership.ROLE_MEMBER
            )
            logger.info(f"[assign_user_to_group] Membership created with ID {membership.id}")
            
            moodle_synced = False
            if group.moodle_id and user.moodle_id:
                logger.info(f"[assign_user_to_group] Syncing to Moodle - Group Moodle ID: {group.moodle_id}, User Moodle ID: {user.moodle_id}")
                moodle_synced = moodle_groups.add_group_members(
                    group_id=group.moodle_id,
                    user_ids=[user.moodle_id]
                )
                logger.info(f"[assign_user_to_group] Moodle sync result: {moodle_synced}")
            else:
                logger.info(f"[assign_user_to_group] Skipping Moodle sync - Group Moodle ID: {group.moodle_id}, User Moodle ID: {user.moodle_id}")
            
            return {
                'success': True,
                'membership_id': membership.id,
                'moodle_synced': moodle_synced
            }
            
    except Exception as e:
        logger.error(f"[assign_user_to_group] Exception occurred: {e}", exc_info=True)
        return {
            'success': False,
            'error': str(e)
        }


def sync_moodle_members_to_groups(grouping_id: int) -> dict:
    try:
        grouping = Grouping.objects.select_related('settings').get(id=grouping_id)
        groups_updated = 0
        moodle_only_total = 0

        for group in grouping.groups.all():
            if not group.moodle_id:
                continue

            moodle_member_data = moodle_groups.get_group_members(group.moodle_id)
            if not moodle_member_data:
                continue
            moodle_user_ids = set()
            for entry in moodle_member_data:
                if isinstance(entry, dict):
                    if 'userids' in entry:
                        moodle_user_ids.update(entry['userids'])
                    elif 'id' in entry:
                        moodle_user_ids.add(entry['id'])

            if not moodle_user_ids:
                continue

            moodle_only_count = 0
            for moodle_uid in moodle_user_ids:
                try:
                    user = User.objects.get(moodle_id=moodle_uid)
                    if not Membership.objects.filter(user=user, group=group).exists():
                        Membership.objects.create(
                            user=user,
                            group=group,
                            role=Membership.ROLE_MEMBER
                        )
                        logger.info(
                            f"[sync_moodle_members] Added Django membership for Moodle user {moodle_uid} to group {group.id}"
                        )
                except User.DoesNotExist:
                    moodle_only_count += 1

            group.moodle_member_count = moodle_only_count
            group.save(update_fields=['moodle_member_count'])
            moodle_only_total += moodle_only_count
            groups_updated += 1

        grouping.last_synced_at = timezone.now()
        grouping.save(update_fields=['last_synced_at'])

        return {
            'success': True,
            'groups_updated': groups_updated,
            'moodle_only_members': moodle_only_total,
        }

    except Grouping.DoesNotExist:
        return {'success': False, 'error': 'Grouping not found'}
    except Exception as e:
        logger.error(f"Error syncing Moodle members: {e}", exc_info=True)
        return {'success': False, 'error': str(e)}


def push_grouping_to_moodle(
    grouping_id: int,
    assignment_id: int,
    grouping_name: str = None
) -> dict:
    try:
        with transaction.atomic():
            grouping = Grouping.objects.get(id=grouping_id)
            
            if not grouping.course_id:
                return {
                    'success': False,
                    'error': 'Course ID not set for grouping. Save grouping settings with a course first.'
                }

            course_id = grouping.course_id
            try:
                assignment_data = get_assignment(
                    course_id=course_id, assignment_id=assignment_id
                )
                cmid = assignment_data.get('cmid', assignment_id)
            except Exception as exc:
                logger.warning(
                    f"Could not fetch assignment cmid for assignment {assignment_id}: {exc}. Falling back to assignment_id."
                )
                cmid = assignment_id

            if not grouping.moodle_id:
                name = grouping_name or f"Assignment {assignment_id} Groups"
                moodle_grouping_id = moodle_groupings.get_or_create_grouping(
                    course_id=course_id,
                    name=name,
                )

                if not moodle_grouping_id:
                    return {
                        'success': False,
                        'error': 'Failed to create grouping on Moodle'
                    }

                grouping.moodle_id = moodle_grouping_id
                grouping.save(update_fields=['moodle_id'])
            else:
                moodle_grouping_id = grouping.moodle_id

            update_result = moodle_groupings.update_assignment_grouping(
                cmid=cmid,
                grouping_id=moodle_grouping_id,
                group_mode=1
            )
            if isinstance(update_result, dict) and not update_result.get('status', True):
                logger.warning(
                    f"update_assignment_grouping returned non-success for cmid={cmid}: {update_result}"
                )

            existing_moodle_grouping = moodle_groupings.get_grouping(moodle_grouping_id)
            existing_moodle_group_ids = set()
            if isinstance(existing_moodle_grouping, list):
                for g in existing_moodle_grouping:
                    groups_in_g = g.get('groups', [])
                    for mg in groups_in_g:
                        if isinstance(mg, dict) and 'id' in mg:
                            existing_moodle_group_ids.add(mg['id'])

            groups_synced = 0
            members_synced = 0

            for group in grouping.groups.all():
                if not group.moodle_id:
                    moodle_group_id = moodle_groups.create_group(
                        course_id=course_id,
                        group_name=group.name,
                        description=f"Group for assignment {assignment_id}"
                    )

                    if moodle_group_id:
                        group.moodle_id = moodle_group_id
                        group.save(update_fields=['moodle_id'])

                        if moodle_group_id not in existing_moodle_group_ids:
                            moodle_groupings.assign_group_to_grouping(
                                grouping_id=moodle_grouping_id,
                                group_id=moodle_group_id
                            )
                        groups_synced += 1
                else:
                    if group.moodle_id not in existing_moodle_group_ids:
                        moodle_groupings.assign_group_to_grouping(
                            grouping_id=moodle_grouping_id,
                            group_id=group.moodle_id
                        )

                if group.moodle_id:
                    members = group.memberships.select_related('user').all()
                    user_ids = [m.user.moodle_id for m in members if m.user.moodle_id]

                    if user_ids:
                        success = moodle_groups.add_group_members(
                            group_id=group.moodle_id,
                            user_ids=user_ids
                        )
                        if success:
                            members_synced += len(user_ids)

            grouping.last_synced_at = timezone.now()
            grouping.save(update_fields=['last_synced_at'])

            sync_moodle_members_to_groups(grouping_id)

            return {
                'success': True,
                'grouping_id': grouping.id,
                'moodle_grouping_id': grouping.moodle_id,
                'groups_synced': groups_synced,
                'members_synced': members_synced
            }

    except Grouping.DoesNotExist:
        return {
            'success': False,
            'error': 'Grouping not found'
        }
    except Exception as e:
        logger.error(f"Error pushing grouping to Moodle: {e}", exc_info=True)
        return {
            'success': False,
            'error': str(e)
        }


def sync_grouping_to_moodle(grouping_id: int) -> dict:
    return push_grouping_to_moodle(
        grouping_id=grouping_id,
        assignment_id=None
    )


def force_group_all_users(grouping_id: int, course_id: int, algorithm: str = 'simple') -> dict:
    from moodle_integration.services.moodle_user_and_courses import get_enrolled_students

    try:
        grouping = Grouping.objects.select_related('settings').get(id=grouping_id)

        if not hasattr(grouping, 'settings'):
            return {'success': False, 'error': 'Grouping settings not found'}

        enrolled = get_enrolled_students(course_id)
        if not enrolled:
            return {'success': False, 'error': 'No enrolled students found'}

        users_assigned = 0
        users_skipped = 0
        errors = []

        for student in enrolled:
            moodle_id = student.get('id')
            if not moodle_id:
                continue

            try:
                user = User.objects.get(moodle_id=moodle_id)
            except User.DoesNotExist:
                logger.info(f"[force_group_all] Skipping Moodle user {moodle_id} - not in Django DB")
                users_skipped += 1
                continue

            existing = Membership.objects.filter(
                user=user,
                group__in=grouping.groups.all()
            ).exists()

            if existing:
                users_skipped += 1
                continue

            find_result = find_best_group_for_user(
                user_id=user.firebase_uid,
                grouping_id=grouping_id,
                algorithm=algorithm,
            )

            if not find_result['success']:
                errors.append(f"User {moodle_id}: {find_result.get('error')}")
                continue

            group = Group.objects.get(id=find_result['group_id'])
            assign_result = assign_user_to_group(
                user=user,
                group=group,
                grouping=grouping,
                remove_existing=False,
            )

            if assign_result['success']:
                users_assigned += 1
            else:
                errors.append(f"User {moodle_id}: {assign_result.get('error')}")

        return {
            'success': True,
            'users_assigned': users_assigned,
            'users_skipped': users_skipped,
            'errors': errors,
        }

    except Grouping.DoesNotExist:
        return {'success': False, 'error': 'Grouping not found'}
    except Exception as e:
        logger.error(f"Error in force_group_all_users: {e}", exc_info=True)
        return {'success': False, 'error': str(e)}


def auto_group_past_deadline_groupings() -> dict:
    now = timezone.now()

    past_deadline_settings = GroupingSettings.objects.filter(
        auto_group_after_enrollment=True,
        enrollment_deadline__lte=now,
    ).select_related('grouping')

    results = []

    for settings in past_deadline_settings:
        grouping = settings.grouping
        if not grouping.course_id:
            results.append({
                'grouping_id': grouping.id,
                'success': False,
                'error': 'No course_id set on grouping',
            })
            continue

        result = force_group_all_users(
            grouping_id=grouping.id,
            course_id=grouping.course_id,
            algorithm='simple',
        )
        result['grouping_id'] = grouping.id
        results.append(result)

    return {
        'success': True,
        'groupings_processed': len(results),
        'results': results,
    }