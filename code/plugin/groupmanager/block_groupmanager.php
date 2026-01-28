<?php
defined('MOODLE_INTERNAL') || die();

require_once __DIR__ . '/lib.php';

class block_groupmanager extends block_base
{
    public function init()
    {
        $this->title = get_string('pluginname', 'block_groupmanager');
    }

    public function applicable_formats() {
        return [
            'site'        => true, 
            'my'          => true, // Dashboard
            'course'      => true, 
            'course-view' => true  
        ];
    }
    public function has_config() {
        return true;
    }

    public function get_content()
    {
        // Ryans original testing Block //
        //////////////////////////////////

        // global $CFG, $PAGE;
        // global $USER, $COURSE;

        // if ($this->content !== null) {
        //     return $this->content;
        // }

        // $this->content = new stdClass();
        // $this->content->text = '';

        // $PAGE->requires->css('/blocks/groupmanager/styles.css');

        // $renderer = new block_groupmanager_renderer();
        // $api_client = new block_groupmanager_api_client();

        // $default_url = block_groupmanager_get_default_api_url();
        // $is_post = $_SERVER['REQUEST_METHOD'] === 'POST';

        // $this->content->text = $renderer->render_block_content(
        //     $default_url,
        //     $is_post,
        //     $api_client
        // );
        // $this->content->footer = $renderer->render_footer(); 


        // return $this->content;
        
        global $USER, $COURSE;

        if ($this->content !== null) {
            return $this->content;
        }
        
        $this->content = new stdClass();

        // Check if we should sync
        $lastsync = get_user_preferences('groupmanager_last_sync', 0);
        
        // if (time() - $lastsync < 3600) {
        // if (false) {
        //     $nextsync = $lastsync + 3600;
        //     $timeuntil = format_time($nextsync - time());
        //     $this->content->text = get_string('syncedrecently', 'block_groupmanager', $timeuntil);
        //     return $this->content;
        // }

        
        $payload = \block_groupmanager\api_client::build_payload($USER, $COURSE);
        try {
            $payload = \block_groupmanager\api_client::build_payload($USER, $COURSE);
            \block_groupmanager\api_client::send_to_django($payload);
            set_user_preference('groupmanager_last_sync', time());
            $this->content->text = get_string('syncsuccess', 'block_groupmanager');

        } catch (Exception $e) {
            $this->content->text = get_string('syncerror', 'block_groupmanager') . ': ' . $e->getMessage();
        }

        $this->content->text = '<pre>' . print_r($payload, true) . '</pre>';

        return $this->content; 
    }

}