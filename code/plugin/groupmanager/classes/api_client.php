<?php
defined('MOODLE_INTERNAL') || die();

class block_groupmanager_api_client {
    public function fetch($url) {
        $context = stream_context_create([
            'http' => [
                'method' => 'GET',
                'header' => "Accept: application/json\r\nUser-Agent: Moodle-Django-Connector/1.0\r\n",
                'timeout' => 10,
                'ignore_errors' => true,
            ],
            'ssl' => [
                'verify_peer' => false,
                'verify_peer_name' => false,
            ],
        ]);

        $response = @file_get_contents($url, false, $context);

        if ($response === false) {
            $last_error = error_get_last();
            return [
                'success' => false,
                'http_code' => null,
                'response' => null,
                'error' => $last_error['message'] ?? 'Unknown error',
            ];
        }

        $http_code = $this->extract_http_code($http_response_header ?? []);
        
        return [
            'success' => true,
            'http_code' => $http_code,
            'response' => $response,
            'error' => null,
        ];
    }
    
    public function fetch_multiple(array $urls) {
        $results = [];
        foreach ($urls as $url) {
            $results[$url] = $this->fetch($url);
        }
        return $results;
    }
    
    private function extract_http_code(array $headers) {
        if (empty($headers[0])) {
            return null;
        }
        
        preg_match('/HTTP\/[0-9\.]+\s+([0-9]+)/', $headers[0], $matches);
        return $matches[1] ?? null;
    }
    
    public function fetch_curl($url) {
        if (!function_exists('curl_init')) {
            return [
                'success' => false,
                'http_code' => null,
                'response' => null,
                'error' => 'cURL not available',
            ];
        }

        $ch = curl_init();
        curl_setopt_array($ch, [
            CURLOPT_URL => $url,
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_HEADER => false,
            CURLOPT_TIMEOUT => 10,
            CURLOPT_HTTPHEADER => ['Accept: application/json', 'User-Agent: Moodle-Django-Connector/1.0'],
            CURLOPT_SSL_VERIFYPEER => false,
            CURLOPT_SSL_VERIFYHOST => false,
        ]);

        $response = curl_exec($ch);
        $http_code = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $error = curl_error($ch);
        curl_close($ch);

        if ($response === false) {
            return [
                'success' => false,
                'http_code' => $http_code,
                'response' => null,
                'error' => $error,
            ];
        }

        return [
            'success' => true,
            'http_code' => $http_code,
            'response' => $response,
            'error' => null,
        ];
    }
}