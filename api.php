<?php
// ============================================================
//  BISTRO RESTAURANT — XAMPP PHP BACKEND
//  File: api.php
//
//  HOW TO USE:
//  1. Place this file in: C:\xampp\htdocs\bistro\api.php
//  2. Make sure bistro_database.sql has been imported first
//  3. Update DB_PASS if you set a MySQL root password
//
//  ENDPOINTS (all via POST with JSON body):
//    action=login          → Login user
//    action=register       → Register new customer
//    action=get_menu       → Get all available menu items
//    action=place_order    → Place a new order
//    action=get_orders     → Admin: get all orders
//    action=update_status  → Admin: update order status
//    action=get_stats      → Admin: dashboard statistics
// ============================================================

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') { exit(0); }

// ---- DB CONFIG ----
define('DB_HOST', 'localhost');
define('DB_NAME', 'bistro_db');
define('DB_USER', 'root');
define('DB_PASS', '');           // Change this if you have a MySQL password
define('DB_PORT', 3306);

// ---- CONNECT ----
function getDB(): PDO {
    static $pdo = null;
    if ($pdo === null) {
        $dsn = "mysql:host=" . DB_HOST . ";port=" . DB_PORT . ";dbname=" . DB_NAME . ";charset=utf8mb4";
        $pdo = new PDO($dsn, DB_USER, DB_PASS, [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false,
        ]);
    }
    return $pdo;
}

// ---- HELPERS ----
function resp(bool $ok, $data = null, string $error = ''): void {
    echo json_encode($ok
        ? ['success' => true,  'data'  => $data]
        : ['success' => false, 'error' => $error]
    );
    exit;
}

function body(): array {
    $raw = file_get_contents('php://input');
    return json_decode($raw, true) ?? [];
}

// ---- ROUTER ----
$b      = body();
$action = $b['action'] ?? ($_GET['action'] ?? '');

try {
    match ($action) {
        'login'          => actionLogin($b),
        'register'       => actionRegister($b),
        'get_menu'       => actionGetMenu(),
        'place_order'    => actionPlaceOrder($b),
        'get_orders'     => actionGetOrders($b),
        'get_user_orders'=> actionGetUserOrders($b),
        'get_order_items'=> actionGetOrderItems($b),
        'get_top_items'  => actionGetTopItems($b),
        'add_feedback'   => actionAddFeedback($b),
        'get_feedback'   => actionGetFeedback(),
        'update_status'  => actionUpdateStatus($b),
        'get_stats'      => actionGetStats($b),
        'add_menu_item'  => actionAddMenuItem($b),
        'delete_menu_item'=> actionDeleteMenuItem($b),
        'toggle_menu_item'=> actionToggleMenuItem($b),
        default          => resp(false, null, "Unknown action: $action")
    };
} catch (PDOException $e) {
    resp(false, null, "Database error: " . $e->getMessage());
} catch (Exception $e) {
    resp(false, null, $e->getMessage());
}

// ============================================================
//  ACTIONS
// ============================================================

function actionLogin(array $b): void {
    $identifier = trim($b['identifier'] ?? '');
    $password   = $b['password'] ?? '';
    if (!$identifier || !$password) resp(false, null, 'Username/email and password are required.');

    $db   = getDB();
    $stmt = $db->prepare("SELECT * FROM users WHERE (email = ? OR username = ?) LIMIT 1");
    $stmt->execute([$identifier, $identifier]);
    $user = $stmt->fetch();

    // NOTE: In production use password_verify($password, $user['password'])
    if (!$user || $user['password'] !== $password) {
        resp(false, null, 'Invalid credentials. Please try again.');
    }

    unset($user['password']);
    resp(true, $user);
}

function actionRegister(array $b): void {
    $name  = trim($b['name']  ?? '');
    $email = trim($b['email'] ?? '');
    $pw    = $b['password'] ?? '';

    if (!$name || !$email || !$pw)     resp(false, null, 'Name, email and password are required.');
    if (strlen($pw) < 6)               resp(false, null, 'Password must be at least 6 characters.');
    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) resp(false, null, 'Invalid email address.');

    $db = getDB();

    // Check duplicate email
    $stmt = $db->prepare("SELECT id FROM users WHERE email = ?");
    $stmt->execute([$email]);
    if ($stmt->fetch()) resp(false, null, 'Email is already registered.');

    // Generate unique username
    $base = strtolower(preg_replace('/\s+/', '_', $name));
    $base = preg_replace('/[^a-z0-9_]/', '', $base);
    $username = $base;
    $i = 1;
    while (true) {
        $s = $db->prepare("SELECT id FROM users WHERE username = ?");
        $s->execute([$username]);
        if (!$s->fetch()) break;
        $username = $base . $i++;
    }

    // NOTE: In production use password_hash($pw, PASSWORD_BCRYPT)
    $db->prepare("INSERT INTO users (name, username, email, password, role) VALUES (?,?,?,?,'customer')")
       ->execute([$name, $username, $email, $pw]);

    $userId = $db->lastInsertId();
    resp(true, ['id' => $userId, 'username' => $username, 'email' => $email, 'name' => $name, 'role' => 'customer']);
}

function actionGetMenu(): void {
    $db   = getDB();
    $stmt = $db->query("SELECT id, name, description, price, category, image_emoji, image_url, available, order_count FROM menu_items ORDER BY category, name");
    resp(true, $stmt->fetchAll());
}

function actionPlaceOrder(array $b): void {
    $orderId = 'ORD-' . time();
    $userId  = $b['user_id']        ?? null;
    $name    = trim($b['name']      ?? '');
    $email   = trim($b['email']     ?? '');
    $phone   = trim($b['phone']     ?? '');
    $address = trim($b['address']   ?? '');
    $items   = $b['items']          ?? [];
    $total   = floatval($b['total'] ?? 0);

    if (!$name || !$email || !$address || empty($items)) {
        resp(false, null, 'Name, email, address and items are required.');
    }

    $db = getDB();
    $db->beginTransaction();

    $db->prepare("INSERT INTO orders (id, user_id, customer_name, customer_email, customer_phone, delivery_address, total, status)
                  VALUES (?,?,?,?,?,?,?,'Confirmed')")
       ->execute([$orderId, $userId ?: null, $name, $email, $phone, $address, $total]);

    $itemStmt = $db->prepare("INSERT INTO order_items (order_id, menu_item_id, item_name, item_price, quantity) VALUES (?,?,?,?,?)");
    $updStmt  = $db->prepare("UPDATE menu_items SET order_count = order_count + ? WHERE id = ?");

    foreach ($items as $item) {
        $itemStmt->execute([
            $orderId,
            $item['id']    ?? null,
            $item['name']  ?? 'Unknown',
            floatval($item['price'] ?? 0),
            intval($item['qty']   ?? $item['quantity'] ?? 1)
        ]);
        if (!empty($item['id'])) {
            $updStmt->execute([intval($item['qty'] ?? $item['quantity'] ?? 1), $item['id']]);
        }
    }

    $db->commit();
    resp(true, ['order_id' => $orderId]);
}

function actionGetOrders(array $b): void {
    // Basic admin check – in production verify a proper session/token
    $db   = getDB();
    $stmt = $db->query("SELECT * FROM v_orders_summary ORDER BY created_at DESC");
    resp(true, $stmt->fetchAll());
}

function actionUpdateStatus(array $b): void {
    $orderId = $b['order_id'] ?? '';
    $status  = $b['status']   ?? '';
    $allowed = ['Confirmed','Preparing','Out for Delivery','Delivered','Cancelled'];

    if (!$orderId || !in_array($status, $allowed)) {
        resp(false, null, 'Invalid order_id or status.');
    }

    $db = getDB();
    $db->prepare("UPDATE orders SET status = ? WHERE id = ?")
       ->execute([$status, $orderId]);

    resp(true, ['order_id' => $orderId, 'status' => $status]);
}

function actionGetStats(array $b): void {
    $db = getDB();

    $stats = [];

    // Total orders
    $stats['total_orders'] = (int) $db->query("SELECT COUNT(*) FROM orders")->fetchColumn();

    // Pending orders
    $stats['pending_orders'] = (int) $db->query(
        "SELECT COUNT(*) FROM orders WHERE status NOT IN ('Delivered','Cancelled')"
    )->fetchColumn();

    // Total revenue
    $stats['total_revenue'] = (float) $db->query(
        "SELECT COALESCE(SUM(total),0) FROM orders"
    )->fetchColumn();

    // Today's orders
    $stats['today_orders'] = (int) $db->query(
        "SELECT COUNT(*) FROM orders WHERE DATE(created_at) = CURDATE()"
    )->fetchColumn();

    // Today's revenue (delivered only)
    $stats['today_revenue'] = (float) $db->query(
        "SELECT COALESCE(SUM(total),0) FROM orders WHERE DATE(created_at)=CURDATE() AND status='Delivered'"
    )->fetchColumn();

    // Total customers
    $stats['total_customers'] = (int) $db->query(
        "SELECT COUNT(*) FROM users WHERE role='customer'"
    )->fetchColumn();

    // Average order value
    $stats['avg_order_value'] = (float) $db->query(
        "SELECT COALESCE(AVG(total),0) FROM orders"
    )->fetchColumn();

    resp(true, $stats);
}

function actionAddMenuItem(array $b): void {
    $name  = trim($b['name'] ?? '');
    $cat   = trim($b['category'] ?? '');
    $price = floatval($b['price'] ?? 0);
    $desc  = trim($b['description'] ?? '');
    $emoji = trim($b['image'] ?? '🍽️');
    if (!$name || $price <= 0) resp(false, null, 'Invalid item details.');
    $db = getDB();
    $db->prepare("INSERT INTO menu_items (name, category, price, description, image_emoji, available) VALUES (?, ?, ?, ?, ?, 1)")
       ->execute([$name, $cat, $price, $desc, $emoji]);
    resp(true, ['id' => $db->lastInsertId()]);
}

function actionDeleteMenuItem(array $b): void {
    $id = intval($b['id'] ?? 0);
    if (!$id) resp(false, null, 'Invalid item id.');
    $db = getDB();
    $db->prepare("DELETE FROM menu_items WHERE id = ?")->execute([$id]);
    resp(true, ['deleted' => $id]);
}

function actionToggleMenuItem(array $b): void {
    $id = intval($b['id'] ?? 0);
    if (!$id) resp(false, null, 'Invalid item id.');
    $db = getDB();
    $db->prepare("UPDATE menu_items SET available = NOT available WHERE id = ?")->execute([$id]);
    resp(true, ['toggled' => $id]);
}

function actionGetOrderItems(array $b): void {
    $orderId = trim($b['order_id'] ?? '');
    if (!$orderId) resp(false, null, 'Order ID is required.');
    $db = getDB();
    $stmt = $db->prepare("SELECT item_name, quantity, item_price, subtotal FROM order_items WHERE order_id = ?");
    $stmt->execute([$orderId]);
    resp(true, $stmt->fetchAll());
}

function actionGetUserOrders(array $b): void {
    $userId = trim($b['user_id'] ?? '');
    if (!$userId) resp(false, null, 'User ID is required.');
    $db = getDB();
    $stmt = $db->prepare("SELECT * FROM v_orders_summary WHERE user_id = ? ORDER BY created_at DESC");
    $stmt->execute([$userId]);
    resp(true, $stmt->fetchAll());
}

function actionGetTopItems(array $b): void {
    $db = getDB();
    $stmt = $db->query("SELECT name, total_sold, total_revenue FROM v_top_items");
    resp(true, $stmt->fetchAll());
}

function actionAddFeedback(array $b): void {
    $userName = trim($b['user_name'] ?? 'Guest');
    $rating = intval($b['rating'] ?? 5);
    $comments = trim($b['comments'] ?? '');
    if (!$comments) resp(false, null, 'Feedback comments are required.');
    
    $db = getDB();
    $db->prepare("INSERT INTO feedback (user_name, rating, comments) VALUES (?, ?, ?)")
       ->execute([$userName, $rating, $comments]);
    resp(true, null, 'Feedback submitted successfully.');
}

function actionGetFeedback(): void {
    $db = getDB();
    $stmt = $db->query("SELECT * FROM feedback ORDER BY created_at DESC");
    resp(true, $stmt->fetchAll());
}
