<?php
defined('MOODLE_INTERNAL') || die();

require_once __DIR__ . '/lib.php';

class block_groupmanager extends block_base
{
    public function init()
    {
        $this->title = get_string('pluginname', 'block_groupmanager');
    }

    public function get_content()
    {
        global $CFG, $PAGE;

        if ($this->content !== null) {
            return $this->content;
        }

        $this->content = new stdClass();
        $this->content->text = '';

        $PAGE->requires->css('/blocks/groupmanager/styles.css');

        $renderer = new block_groupmanager_renderer();
        $api_client = new block_groupmanager_api_client();

        $default_url = block_groupmanager_get_default_api_url();
        $is_post = $_SERVER['REQUEST_METHOD'] === 'POST';

        $this->content->text = $renderer->render_block_content(
            $default_url,
            $is_post,
            $api_client
        );
        $this->content->footer = $renderer->render_footer();

        return $this->content;
    }
}
