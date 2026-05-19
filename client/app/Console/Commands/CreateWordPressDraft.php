<?php

namespace App\Console\Commands;

use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Http;
use Illuminate\Http\Client\ConnectionException;

#[Signature('app:create-word-press-draft {--url= : URL адреса WordPress сайту} {--login= : Логін користувача WP} {--password= : Пароль додатку (Application Password)}')]
#[Description('Створює чернетку поста на WordPress сайті через REST API')]
class CreateWordPressDraft extends Command
{
    /**
     * Execute the console command.
     */
    public function handle(): int
    {
        // Пріоритет: CLI-опції, потім значення з .env (через config)
        $url = $this->option('url') ?: config('services.wordpress.url');
        $login = $this->option('login') ?: config('services.wordpress.login');
        $password = $this->option('password') ?: config('services.wordpress.password');

        if (!$url || !$login || !$password) {
            $this->error('Error: Required parameters (URL, login, or password) are missing. Please check the .env configuration.');
            return Command::FAILURE;
        }

        $this->info("Sending request to WordPress at: {$url}...");

        try {
            $apiUrl = rtrim($url, '/') . '/?rest_route=/wp/v2/posts';

            // Надсилаємо стандартний Basic Auth із нашим паролем з .env
            $response = Http::withBasicAuth($login, $password)
                ->timeout(5)
                ->post($apiUrl, [
                    'title' => 'Test post from Laravel 13',
                    'content' => 'Hello! This is a draft post created automatically via REST API.',
                    'status' => 'draft',
                ]);

            if ($response->successful()) {
                $postId = $response->json('id');
                $this->info("Success! Created post ID: {$postId}");
                return Command::SUCCESS;
            }

            $statusCode = $response->status();
            $errorData = $response->json();
            $errorMessage = $errorData['message'] ?? $response->body() ?: 'Unknown server error';

            $this->error("Server error (HTTP {$statusCode}): {$errorMessage}");
            return Command::FAILURE;

        } catch (ConnectionException $e) {
            $this->error("Connection error: Site is unavailable or timeout exceeded.");
            return Command::FAILURE;
        } catch (\Exception $e) {
            $this->error("A critical error has occurred: " . $e->getMessage());
            return Command::FAILURE;
        }
    }
}
