<?php
defined('MOODLE_INTERNAL') || die();

$capabilities = array(
    'local/groupmanager:view' => array(
        'captype' => 'read',
        'contextlevel' => CONTEXT_COURSE,
        'archetypes' => array(
            'manager' => CAP_ALLOW,
            'editingteacher' => CAP_ALLOW,
        ),
    ),
);
