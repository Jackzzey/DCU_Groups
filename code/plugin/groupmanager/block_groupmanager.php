<?php
defined('MOODLE_INTERNAL') || die();

require_once __DIR__ . '/lib.php';

class block_groupmanager extends block_base
{
    public function init()
    {
        $this->title = get_string('pluginname', 'block_groupmanager');
    }

    public function applicable_formats()
    {
        return [
            'course'      => true,
            'course-view' => true,
        ];
    }

    public function has_config()
    {
        return true;
    }
    private function get_full_flutter_url($path, $params = [])
    {
        $base = get_config('block_groupmanager', 'flutter_url');
        
        // Fallback if not set in admin settings
        if (empty($base)) {
            $base = 'http://localhost:5243';
        }

        $base = rtrim($base, '/');
        $path = '/' . ltrim($path, '/');

        // would need changing with different url policy
        $url = $base . '/#' . $path;

        if (!empty($params)) {
            $connector = (strpos($url, '?') === false) ? '?' : '&';
            $url .= $connector . http_build_query($params);
        }

        return $url;
    }

    public function get_content()
    {
        global $USER, $COURSE, $PAGE;

        if ($this->content !== null) {
            return $this->content;
        }

        $this->content         = new stdClass();
        $this->content->text   = '';
        $this->content->footer = '';

        if (!$COURSE || $COURSE->id == SITEID) {
            return $this->content;
        }

        try {
            $payload = \block_groupmanager\api_client::build_payload($USER, $COURSE);
            \block_groupmanager\api_client::send_to_django($payload);
            set_user_preference('groupmanager_last_sync', time());
        } catch (Exception $e) {
        }

        $context    = context_course::instance($COURSE->id);
        $is_teacher = has_capability('moodle/course:manageactivities', $context);

        if (!$is_teacher) {
            $this->content->text = $this->render_student_view();
            return $this->content;
        }

        if (
            $_SERVER['REQUEST_METHOD'] === 'POST'
            && isset($_POST['groupmanager_save_settings'])
            && confirm_sesskey()
        ) {
            $this->content->text = $this->handle_settings_submission($COURSE->id);
            return $this->content;
        }

        $this->content->text = $this->render_teacher_form($COURSE);
        return $this->content;
    }

    private function render_student_view()
    {
        global $CFG;

        $full_flutter_url = $this->get_full_flutter_url('/academia');
        
        $redirect_url = $CFG->wwwroot . '/local/redirector/local_redirector.php?return=' . urlencode($full_flutter_url);

        return html_writer::div(
            html_writer::tag('p', get_string('open_in_app_desc', 'block_groupmanager')) .
            html_writer::link(
                $redirect_url,
                get_string('open_in_app', 'block_groupmanager'),
                ['class' => 'btn btn-primary block-groupmanager-btn-full']
            ),
            'block-groupmanager-student-view'
        );
    }

    private function render_teacher_form($course)
    {
        global $PAGE;

        $assignments = [];
        try {
            $cms = get_all_instances_in_course('assign', $course);
            foreach ($cms as $cm) {
                $assignments[$cm->id] = format_string($cm->name);
            }
        } catch (Exception $e) {}

        if (empty($assignments)) {
            return html_writer::div(
                get_string('no_assignments', 'block_groupmanager'),
                'block-groupmanager-notice'
            );
        }

        $form_action = $PAGE->url->out(false);

        $html  = html_writer::tag('h5', get_string('teacher_settings_title', 'block_groupmanager'), ['class' => 'block-groupmanager-section-title']);
        $html .= html_writer::start_tag('form', ['method' => 'POST', 'action' => $form_action, 'class'  => 'block-groupmanager-settings-form']);

        $html .= html_writer::empty_tag('input', ['type' => 'hidden', 'name' => 'sesskey', 'value' => sesskey()]);
        $html .= html_writer::empty_tag('input', ['type' => 'hidden', 'name' => 'groupmanager_save_settings', 'value' => '1']);
        $html .= html_writer::empty_tag('input', ['type' => 'hidden', 'name' => 'course_id', 'value' => $course->id]);

        // Assignment Selection
        $html .= $this->field_group(
            get_string('assignment', 'block_groupmanager'),
            html_writer::select($assignments, 'assignment_id', '', ['' => get_string('select_assignment', 'block_groupmanager')], ['class' => 'block-groupmanager-select custom-select', 'required' => 'required'])
        );

        // Group Sizes
        $html .= html_writer::tag('p', get_string('group_size_section', 'block_groupmanager'), ['class' => 'block-groupmanager-section-subtitle']);
        $html .= $this->field_group(get_string('max_group_size', 'block_groupmanager'), html_writer::empty_tag('input', ['type' => 'number', 'name' => 'max_group_size', 'value' => '5', 'min' => '2', 'max' => '20', 'class' => 'block-groupmanager-input form-control', 'required' => 'required']));
        $html .= $this->field_group(get_string('min_group_size', 'block_groupmanager'), html_writer::empty_tag('input', ['type' => 'number', 'name' => 'min_group_size', 'value' => '2', 'min' => '1', 'max' => '10', 'class' => 'block-groupmanager-input form-control', 'required' => 'required']));

        // Deadline
        $html .= html_writer::tag('p', get_string('enrollment_section', 'block_groupmanager'), ['class' => 'block-groupmanager-section-subtitle']);
        $html .= $this->field_group(get_string('enrollment_deadline', 'block_groupmanager'), html_writer::empty_tag('input', ['type' => 'datetime-local', 'name' => 'enrollment_deadline', 'class' => 'block-groupmanager-input form-control']));
        $html .= $this->checkbox_field('auto_group_after_enrollment', get_string('auto_group_after_deadline', 'block_groupmanager'), get_string('auto_group_after_deadline_desc', 'block_groupmanager'), true);

        // Policies & Alg
        $html .= $this->field_group(get_string('late_joiner_policy', 'block_groupmanager'), html_writer::select(['fill_gaps' => get_string('late_joiner_fill_gaps', 'block_groupmanager'), 'overflow' => get_string('late_joiner_overflow', 'block_groupmanager')], 'late_joiner_policy', 'fill_gaps', null, ['class' => 'block-groupmanager-select custom-select']));
        $html .= html_writer::tag('p', get_string('algorithm_features', 'block_groupmanager'), ['class' => 'block-groupmanager-section-subtitle']);
        $html .= $this->checkbox_field('professional_networking', get_string('professional_networking', 'block_groupmanager'), get_string('professional_networking_desc', 'block_groupmanager'), false);
        $html .= $this->checkbox_field('heterogeneous_grouping', get_string('heterogeneous_grouping', 'block_groupmanager'), get_string('heterogeneous_grouping_desc', 'block_groupmanager'), false);
        $html .= $this->checkbox_field('allow_recollaboration', get_string('allow_recollaboration', 'block_groupmanager'), get_string('allow_recollaboration_desc', 'block_groupmanager'), true);

        $html .= html_writer::div(html_writer::tag('button', get_string('save_and_open', 'block_groupmanager'), ['type' => 'submit', 'class' => 'btn btn-primary block-groupmanager-btn-full']), 'block-groupmanager-form-actions');

        $html .= html_writer::end_tag('form');
        return html_writer::div($html, 'block-groupmanager-teacher-form');
    }
    private function handle_settings_submission($course_id)
    {
        global $CFG;

        $assignment_id = optional_param('assignment_id', 0, PARAM_INT);
        if (!$assignment_id) {
            return $this->render_alert('danger', get_string('error_no_assignment', 'block_groupmanager'));
        }

        $max_group_size = max(2, min(20, optional_param('max_group_size', 5, PARAM_INT)));
        $min_group_size = max(1, min(10, optional_param('min_group_size', 2, PARAM_INT)));

        if ($min_group_size > $max_group_size) {
            return $this->render_alert('danger', get_string('error_size_mismatch', 'block_groupmanager'));
        }

        $raw_deadline = optional_param('enrollment_deadline', '', PARAM_TEXT);
        $enrollment_deadline = (!empty($raw_deadline) && substr_count($raw_deadline, ':') === 1) ? $raw_deadline . ':00' : $raw_deadline;

        $settings = [
            'max_group_size'              => $max_group_size,
            'min_group_size'              => $min_group_size,
            'enrollment_deadline'         => $enrollment_deadline,
            'auto_group_after_enrollment' => isset($_POST['auto_group_after_enrollment']),
            'late_joiner_policy'          => optional_param('late_joiner_policy', 'fill_gaps', PARAM_ALPHA),
            'professional_networking'     => isset($_POST['professional_networking']),
            'heterogeneous_grouping'      => isset($_POST['heterogeneous_grouping']),
            'allow_recollaboration'       => isset($_POST['allow_recollaboration']),
        ];

        try {
            $result = \block_groupmanager\api_client::save_grouping_settings((int)$course_id, $assignment_id, $settings);
        } catch (Exception $e) {
            return $this->render_alert('danger', $e->getMessage());
        }

        if (!$result || !empty($result['error'])) {
            return $this->render_alert('danger', $result['error'] ?? get_string('error_save_failed', 'block_groupmanager'));
        }

        $success_msg = get_string('save_success', 'block_groupmanager');
        if (!empty($result['groups_generated'])) {
            $success_msg .= ' ' . get_string('groups_generated', 'block_groupmanager', $result['groups_generated']);
        }

        $full_flutter_url = $this->get_full_flutter_url('/academia/teacher-setup', [
            'courseId' => (int)$course_id,
            'assignmentId' => $assignment_id
        ]);

        $redirect_url = $CFG->wwwroot . '/local/redirector/local_redirector.php?return=' . urlencode($full_flutter_url);

        $js = html_writer::tag('script', 'setTimeout(function(){ window.location.href = ' . json_encode($redirect_url) . '; }, 1200);');

        $open_link = html_writer::link($redirect_url, get_string('open_in_app', 'block_groupmanager'), ['class' => 'btn btn-primary block-groupmanager-btn-full']);

        return $this->render_alert('success', $success_msg) . html_writer::div($open_link, 'block-groupmanager-form-actions') . $js;
    }
    private function field_group($label_text, $input_html)
    {
        return html_writer::div(html_writer::tag('label', $label_text, ['class' => 'block-groupmanager-label']) . $input_html, 'block-groupmanager-field');
    }

    private function checkbox_field($name, $label_text, $description, $checked)
    {
        $attrs = ['type' => 'checkbox', 'name' => $name, 'value' => '1', 'id' => 'gm_' . $name, 'class' => 'block-groupmanager-checkbox'];
        if ($checked) $attrs['checked'] = 'checked';

        $row = html_writer::div(html_writer::empty_tag('input', $attrs) . html_writer::tag('label', $label_text, ['for' => 'gm_' . $name, 'class' => 'block-groupmanager-check-label']), 'block-groupmanager-check-row');
        return html_writer::div($row . html_writer::tag('small', $description, ['class' => 'block-groupmanager-check-desc']), 'block-groupmanager-field block-groupmanager-check-field');
    }

    private function render_alert($type, $message)
    {
        return html_writer::div(htmlspecialchars($message), 'block-groupmanager-alert alert alert-' . $type);
    }
}