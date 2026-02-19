<?php
defined('MOODLE_INTERNAL') || die();

$string['pluginname']  = 'Group Manager';
$string['title']       = 'Course Group Manager';
$string['groupmanager'] = 'Group Manager';

$string['groupmanager:addinstance']   = 'Add a new Group Manager block';
$string['groupmanager:myaddinstance'] = 'Add a new Group Manager block to dashboard';

$string['apiurl']       = 'Sync API URL';
$string['apiurl_desc']  = 'Full URL of the course-sync endpoint on the Django server (used to push enrollment data).';
$string['apitoken']     = 'API Token (MOODLE_SECRET)';
$string['apitoken_desc'] = 'Must match the MOODLE_SECRET environment variable set on the Django server. Used as the Bearer token for all server requests.';
$string['server_url']      = 'Server Base URL';
$string['server_url_desc'] = 'Base URL of the Django server used for grouping-settings API calls (e.g. http://django-server:8082 within Docker, or https://dcu-groups.eu in production).';

$string['syncsuccess']    = 'Data synced successfully';
$string['syncedrecently'] = 'Data was synced recently';
$string['syncerror']      = 'Error syncing data to Django';

$string['open_in_app']      = 'Open in App';
$string['open_in_app_desc'] = 'View your group assignments in the DCU Groups app.';

$string['teacher_settings_title'] = 'Group Settings Setup';
$string['group_size_section']     = 'Group Size Limits';
$string['enrollment_section']     = 'Enrollment Settings';
$string['algorithm_features']     = 'Algorithm Features';

$string['assignment']        = 'Assignment';
$string['select_assignment'] = 'Select an assignment…';
$string['no_assignments']    = 'No assignments found in this course.';

$string['max_group_size'] = 'Maximum Group Size';
$string['min_group_size'] = 'Minimum Group Size';

$string['enrollment_deadline']            = 'Enrollment Deadline';
$string['auto_group_after_deadline']      = 'Auto-Group After Deadline';
$string['auto_group_after_deadline_desc'] = 'Automatically assign remaining students when the deadline passes.';

$string['late_joiner_policy']   = 'Late Joiner Policy';
$string['late_joiner_fill_gaps'] = 'Fill Gaps';
$string['late_joiner_overflow']  = 'Overflow';

$string['professional_networking']      = 'Social Mixing';
$string['professional_networking_desc'] = 'Encourage professional networking by mixing students from different backgrounds.';

$string['heterogeneous_grouping']      = 'Diversify Groups';
$string['heterogeneous_grouping_desc'] = 'Create heterogeneous groups based on student attributes.';

$string['allow_recollaboration']      = 'Allow Re-collaboration';
$string['allow_recollaboration_desc'] = 'Students can work together across multiple assignments.';

$string['save_and_open']      = 'Save Settings & Open in App';
$string['save_success']       = 'Group settings saved successfully!';
$string['groups_generated']   = '{$a} groups created on the server.';

$string['error_no_assignment'] = 'Please select an assignment before saving.';
$string['error_size_mismatch'] = 'Minimum group size cannot exceed maximum group size.';
$string['error_save_failed']   = 'Failed to save settings on the server. Please check the Server Base URL in block settings and try again.';
$string['error_no_server_url'] = 'Server Base URL is not configured. Please set it in the block administration settings.';

$string['flutter_url'] = 'Flutter App Base URL';
$string['flutter_url_desc'] = 'The base URL for the Flutter Web application (e.g., http://localhost:5243 or https://groups-6627d.web.app). Do not include a trailing slash.';