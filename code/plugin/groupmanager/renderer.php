<?php
defined('MOODLE_INTERNAL') || die();

class block_groupmanager_renderer {
    public function render_block_content($default_url, $is_post, $api_client) {
        $output = '';
        $output .= $this->render_debug_info($default_url);
        $output .= $this->render_test_form($default_url);
        
        if ($is_post) {
            $output .= $this->handle_post_requests($default_url, $api_client);
        }
        
        $output .= $this->render_automated_tests($api_client);
        $output .= $this->render_batch_operations();
        
        if ($is_post && isset($_POST['batch_test'])) {
            $output .= $this->handle_batch_test($api_client);
        }
        
        return $output;
    }
    
    public function render_footer() {
        return html_writer::tag('div', 
            'Group Manager Block - Using PHP to fetch from Django API',
            ['class' => 'block-groupmanager-footer']
        );
    }
    
    private function render_debug_info($default_url) {
        return html_writer::div(
            html_writer::tag('h4', 'Debug information:') .
            html_writer::tag('p', 'Default API URL: ' . $default_url),
            'block-groupmanager-debug'
        );
    }
    
    private function render_test_form($default_url) {
        $form = html_writer::start_tag('form', ['method' => 'POST', 'action' => '']);
        $form .= html_writer::div(
            html_writer::tag('label', 'API URL:', ['for' => 'api_url']) .
            html_writer::empty_tag('input', [
                'type' => 'text',
                'id' => 'api_url',
                'name' => 'api_url',
                'value' => $default_url,
                'placeholder' => 'Enter API URL',
            ]),
            'block-groupmanager-form-group'
        );
        
        $form .= html_writer::div(
            html_writer::tag('button', 'Test Connection', [
                'type' => 'submit',
                'name' => 'test_connection',
            ]) .
            html_writer::tag('button', 'Test Default URL', [
                'type' => 'submit',
                'name' => 'test_default',
            ]),
            'block-groupmanager-button-group'
        );
        
        $form .= html_writer::end_tag('form');
        
        return html_writer::div(
            html_writer::tag('h4', 'Test Django API Connection:') . $form,
            'block-groupmanager-test-form'
        );
    }
    
    private function handle_post_requests($default_url, $api_client) {
        $test_url = $this->get_test_url_from_post($default_url);
        
        if (!$test_url) {
            return '';
        }
        
        $result = $api_client->fetch($test_url);
        return $this->render_test_result($test_url, $result);
    }
    
    private function get_test_url_from_post($default_url) {
        if (isset($_POST['test_default'])) {
            return $default_url;
        }
        
        if (isset($_POST['test_connection']) && !empty($_POST['api_url'])) {
            return trim($_POST['api_url']);
        }
        
        return null;
    }
    
    private function render_test_result($url, $result) {
        $success_class = $result['success'] ? 'success' : 'error';
        $border_color = $result['success'] ? '#28a745' : '#dc3545';
        $bg_color = $result['success'] ? '#e8f5e8' : '#f8d7da';
        
        $content = html_writer::tag('h4', 'Test Results:');
        $content .= html_writer::tag('p', 'Tested URL: ' . $url);
        
        if ($result['success']) {
            $content .= html_writer::tag('p', 'Y SUCCESS - HTTP ' . $result['http_code'], 
                ['class' => 'block-groupmanager-success']
            );
            $content .= html_writer::tag('pre', htmlspecialchars($result['response']), 
                ['class' => 'block-groupmanager-response']
            );
            
            $decoded = json_decode($result['response'], true);
            if (json_last_error() === JSON_ERROR_NONE) {
                $content .= $this->render_json_response($decoded);
            }
        } else {
            $content .= html_writer::tag('p', 'N FAILED', ['class' => 'block-groupmanager-error']);
            $content .= html_writer::tag('p', 'Error: ' . $result['error']);
            
            if (!empty($result['http_code'])) {
                $content .= html_writer::tag('p', 'HTTP Code: ' . $result['http_code']);
            }
        }
        
        return html_writer::div($content, 'block-groupmanager-test-results ' . $success_class);
    }
    
    private function render_json_response($data) {
        $output = html_writer::tag('h5', 'Parsed JSON Response:');
        $output .= html_writer::start_tag('ul');
        
        foreach ($data as $key => $value) {
            if (is_array($value)) {
                $value = json_encode($value, JSON_PRETTY_PRINT);
            }
            $output .= html_writer::tag('li', 
                html_writer::tag('strong', $key . ':') . ' ' . htmlspecialchars($value)
            );
        }
        
        $output .= html_writer::end_tag('ul');
        return $output;
    }
    
    private function render_automated_tests($api_client) {
        global $CFG;
        require_once($CFG->dirroot . '/blocks/groupmanager/lib.php');
        
        $test_urls = block_groupmanager_get_test_urls();
        $output = html_writer::tag('h4', 'Automated Connection Tests:');
        
        foreach ($test_urls as $label => $url) {
            $result = $api_client->fetch($url);
            $output .= $this->render_test_item($label, $url, $result);
        }
        
        return html_writer::div($output, 'block-groupmanager-automated-tests');
    }
    
    private function render_test_item($label, $url, $result) {
        $success_class = $result['success'] ? 'success' : 'error';
        $border_color = $result['success'] ? '#28a745' : '#dc3545';
        $bg_color = $result['success'] ? '#f8fff8' : '#fff8f8';
        
        $content = html_writer::tag('strong', $label . ': ');
        $content .= html_writer::tag('span', $url, ['class' => 'block-groupmanager-url']);
        
        if ($result['success']) {
            $content .= html_writer::tag('span', ' Y Connected (HTTP ' . $result['http_code'] . ')',
                ['class' => 'block-groupmanager-status success']
            );
            
            $preview = substr($result['response'], 0, 100);
            if (strlen($result['response']) > 100) {
                $preview .= '...';
            }
            
            $content .= html_writer::div('Response: ' . htmlspecialchars($preview),
                'block-groupmanager-response-preview'
            );
        } else {
            $content .= html_writer::tag('span', ' N Failed: ' . $result['error'],
                ['class' => 'block-groupmanager-status error']
            );
        }
        
        return html_writer::div($content, 'block-groupmanager-test-item ' . $success_class);
    }
    
    private function render_batch_operations() {
        global $CFG;
        require_once($CFG->dirroot . '/blocks/groupmanager/lib.php');
        
        $endpoints = block_groupmanager_get_batch_endpoints();
        $base_url = 'http://django-server:8082/';
        
        $form = html_writer::start_tag('form', ['method' => 'POST']);
        $form .= html_writer::empty_tag('input', [
            'type' => 'hidden',
            'name' => 'batch_test',
            'value' => '1',
        ]);
        
        $form .= html_writer::tag('p', 'Test multiple endpoints at once:');
        $form .= html_writer::start_div('block-groupmanager-endpoint-list');
        
        foreach ($endpoints as $endpoint => $label) {
            $full_url = $base_url . ltrim($endpoint, '/');
            $form .= html_writer::div(
                html_writer::checkbox('endpoints[]', $full_url, true, '',
                    ['id' => 'endpoint_' . md5($endpoint)]
                ) .
                html_writer::tag('label', $label . ' (' . $full_url . ')',
                    ['for' => 'endpoint_' . md5($endpoint)]
                ),
                'block-groupmanager-endpoint-item'
            );
        }
        
        $form .= html_writer::end_div();
        $form .= html_writer::tag('button', 'Run Batch Test', ['type' => 'submit']);
        $form .= html_writer::end_tag('form');
        
        return html_writer::div(
            html_writer::tag('h4', 'Batch Operations:') . $form,
            'block-groupmanager-batch-operations'
        );
    }
    
    private function handle_batch_test($api_client) {
        if (empty($_POST['endpoints'])) {
            return '';
        }
        
        $results = $api_client->fetch_multiple($_POST['endpoints']);
        $success_count = 0;
        
        $output = html_writer::tag('h4', 'Batch Test Results:');
        
        foreach ($results as $url => $result) {
            $output .= $this->render_batch_result_item($url, $result);
            if ($result['success']) {
                $success_count++;
            }
        }
        
        $total_count = count($results);
        $output .= html_writer::tag('p', 
            "Summary: {$success_count}/{$total_count} endpoints successful",
            ['class' => 'block-groupmanager-summary']
        );
        
        return html_writer::div($output, 'block-groupmanager-batch-results');
    }
    
    private function render_batch_result_item($url, $result) {
        $success_class = $result['success'] ? 'success' : 'error';
        
        $content = html_writer::tag('strong', $url);
        
        if ($result['success']) {
            $content .= html_writer::tag('span', ' Y HTTP ' . $result['http_code'],
                ['class' => 'block-groupmanager-status success']
            );
        } else {
            $content .= html_writer::tag('span', ' N ' . $result['error'],
                ['class' => 'block-groupmanager-status error']
            );
        }
        
        return html_writer::div($content, 'block-groupmanager-batch-item ' . $success_class);
    }
}