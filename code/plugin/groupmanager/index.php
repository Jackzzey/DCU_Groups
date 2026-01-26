<?php
defined('MOODLE_INTERNAL') || die();

class block_myplugin extends block_base {

    public function init() {
        $this->title = get_string('pluginname', 'block_myplugin');
    }

    public function get_content() {
        global $CFG;

        if ($this->content !== null) {
            return $this->content;
        }

        $this->content = new stdClass();
        $this->content->text = '';

        // Django API URL from environment variable or default
        $django_api = getenv('MOODLE_DJANGO_API') ?: 'http://plugin-backend:8000/api/test/';

        // Call Django API
        try {
            $response = file_get_contents($django_api);
            if ($response === FALSE) {
                $this->content->text = "Failed to reach Django API";
            } else {
                $this->content->text = "Django API says: " . htmlspecialchars($response);
            }
        } catch (Exception $e) {
            $this->content->text = "Error contacting Django API: " . $e->getMessage();
        }

        $this->content->footer = '';

        return $this->content;
    }
}
