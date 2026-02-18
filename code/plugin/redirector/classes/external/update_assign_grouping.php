<?php
namespace local_redirector\external;

defined('MOODLE_INTERNAL') || die();

use core_external\external_api;
use core_external\external_function_parameters;
use core_external\external_value;
use core_external\external_single_structure;

class update_assign_grouping extends external_api {

    public static function execute_parameters() {
        return new external_function_parameters([
            'cmid' => new external_value(PARAM_INT, 'Course Module ID'),
            'groupingid' => new external_value(PARAM_INT, 'Grouping ID'),
            'groupmode' => new external_value(PARAM_INT, 'Group Mode', VALUE_DEFAULT, 1),
        ]);
    }

    public static function execute($cmid, $groupingid, $groupmode) {
        global $CFG;
        require_once($CFG->dirroot . '/course/lib.php');

        $params = self::validate_parameters(self::execute_parameters(), [
            'cmid' => $cmid,
            'groupingid' => $groupingid,
            'groupmode' => $groupmode,
        ]);

        $cm = get_coursemodule_from_id('', $params['cmid'], 0, false, MUST_EXIST);
        $coursecontext = \context_course::instance($cm->course);

        self::validate_context($coursecontext);
        require_capability('moodle/course:manageactivities', $coursecontext);

        $moduleinfo = new \stdClass();
        $moduleinfo->id = $cm->id;
        $moduleinfo->course = $cm->course;
        $moduleinfo->groupingid = $params['groupingid'];
        $moduleinfo->groupmode = $params['groupmode'];

        update_module($moduleinfo);

        return [
            'status' => true,
            'cmid' => $cm->id
        ];
    }

    public static function execute_returns() {
        return new external_single_structure([
            'status' => new external_value(PARAM_BOOL, 'Success'),
            'cmid' => new external_value(PARAM_INT, 'CMID'),
        ]);
    }
}