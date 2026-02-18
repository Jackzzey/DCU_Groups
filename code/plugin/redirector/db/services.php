<?php
$functions = [
    'local_redirector_update_assign_grouping' => [
        'classname'   => 'local_redirector\external\update_assign_grouping',
        'methodname'  => 'execute',
        'description' => 'Updates assignment grouping',
        'type'        => 'write',
        'ajax'        => true,
        'capabilities'=> 'moodle/course:manageactivities',
    ],
];