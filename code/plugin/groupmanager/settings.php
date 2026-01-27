<?php
defined('MOODLE_INTERNAL') || die();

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
}
