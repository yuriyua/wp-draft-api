# WordPress Draft API Integration

A dockerized development environment that integrates a Laravel 13 client with a WordPress instance. Upon startup, the Laravel client automatically communicates with the WordPress REST API to create a draft post.

## Features

- **MariaDB database** preconfigured for WordPress.
- **WordPress server** with auto-installation and configuration.
- **Secure API Authentication**: Uses native WordPress Application Passwords registered dynamically during startup without writing credentials to files or utilizing shared volumes.
- **Apache config** preconfigured to allow passing the HTTP `Authorization` header to PHP.
- **Auto-execution**: The client container waits for the WordPress service to become healthy, automatically runs the draft post creation command, and remains active for further interactions.

---

## Requirements

- [Docker](https://www.docker.com/)
- [Docker Compose](https://docs.docker.com/compose/)

---

## Quick Start

### 1. Configure the environment
Ensure you have a `.env` file in the root directory (based on `.env.example`):
```env
# Database configurations
DB_NAME=wordpress_db
DB_USER=wp_user
DB_PASSWORD=wp_secure_password
DB_ROOT_PASSWORD=root_secure_password

# WordPress configurations
WP_VERSION=6.9.4
WP_URL=http://localhost:8080
WP_TITLE="WP Test Site"
WP_ADMIN_USER=admin
WP_ADMIN_PASSWORD=admin_password
WP_ADMIN_EMAIL=admin@example.com

# Pre-defined API Password for Laravel
WP_APPLICATION_PASSWORD=Qwerty0~
```

### 2. Start the containers
Run the following command to build and launch all services in the background:
```bash
docker compose up --build -d
```

---

## Verifying the Results

### 1. View logs of the auto-run draft creation
To check if the draft was successfully created when the containers started, run:
```bash
docker compose logs client
```
**Expected Output:**
```text
laravel_client  | Sending request to WordPress at: http://server:80...
laravel_client  | Success! Created post ID: 1
```

### 2. Check the draft in WordPress Dashboard
1. Open your browser and go to: [http://localhost:8080](http://localhost:8080)
2. Log in using the admin credentials from your `.env`:
   - **Username:** `admin`
   - **Password:** `admin_password`
3. Navigate to **Posts** -> **All Posts** -> **Drafts**. You will see the draft posts created by the Laravel client.

### 3. Run the draft creation command manually
You can trigger the Artisan command manually at any time within the running client container:
```bash
docker compose exec client php artisan app:create-word-press-draft
```

---

## Services Architecture

- **`db`** (`mariadb:10.6`): Database container.
- **`server`** (Custom WordPress image): WordPress application container. Its entrypoint script handles database readiness, WordPress core download/install, Apache authorization fixes, and registers the pre-defined `WP_APPLICATION_PASSWORD` securely in the database.
- **`client`** (Custom PHP Alpine image): Mounts the Laravel client code and executes the draft creator script once the server is healthy. The core logic of the draft creation is located at: `client/app/Console/Commands/CreateWordPressDraft.php`.
