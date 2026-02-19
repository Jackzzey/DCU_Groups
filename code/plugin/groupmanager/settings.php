<?php
defined('MOODLE_INTERNAL') || die();

// dont forget to set in moodle settings, should ask on reload

if ($hassiteconfig) {
    $settings->add(new admin_setting_configtext(
        'block_groupmanager/apiurl',
        get_string('apiurl', 'block_groupmanager'),
        get_string('apiurl_desc', 'block_groupmanager'),
        '',
        PARAM_URL
    ));

    $settings->add(new admin_setting_configpasswordunmask(
        'block_groupmanager/api_token',
        get_string('apitoken', 'block_groupmanager'),
        get_string('apitoken_desc', 'block_groupmanager'),
        ''
    ));

    $settings->add(new admin_setting_configtext(
        'block_groupmanager/server_url',
        get_string('server_url', 'block_groupmanager'),
        get_string('server_url_desc', 'block_groupmanager'),
        'http://django-server:8082',
        PARAM_URL
    ));

    $settings->add(new admin_setting_configtext(
        'block_groupmanager/flutter_url',
        get_string('flutter_url', 'block_groupmanager'),
        get_string('flutter_url_desc', 'block_groupmanager'),
        'http://localhost:5243',
        PARAM_URL
    ));
}