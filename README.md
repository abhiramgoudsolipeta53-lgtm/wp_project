# 🍽️ Bistro Restaurant — Setup Guide

## Files Included

| File | Description |
|------|-------------|
| `login.html` | Customer login & registration page |
| `admin-login.html` | Admin portal login |
| `menu.html` | Food ordering page |
| `admin-dashboard.html` | Admin control panel |
| `bistro_database.sql` | MySQL database (import into XAMPP) |
| `api.php` | PHP backend API for XAMPP |

---

## ▶️ Option A — Run Without a Database (Instant)

All HTML files work **completely standalone** using `localStorage`.
Just open any file in a browser — no server needed.

**Test Credentials:**
- Customer: `johndoe` / `john123`
- Customer: `sarah_smith` / `password123`
- Admin: `admin` / `admin123`

---

## ▶️ Option B — Connect to XAMPP MySQL Database

### Step 1: Start XAMPP
1. Open **XAMPP Control Panel**
2. Click **Start** for **Apache** and **MySQL**

### Step 2: Import the Database
1. Open your browser → go to `http://localhost/phpmyadmin`
2. Click the **"Import"** tab (top menu)
3. Click **"Choose File"** → select `bistro_database.sql`
4. Click **"Go"** at the bottom
5. You'll see: ✅ *"Import has been successfully finished"*

### Step 3: Place Files on the Server
1. Copy the entire `bistro/` folder to:
   - **Windows:** `C:\xampp\htdocs\bistro\`
   - **Mac:** `/Applications/XAMPP/htdocs/bistro/`
2. Your site is now at: `http://localhost/bistro/login.html`

### Step 4: Configure the API (optional)
Open `api.php` and update if needed:
```php
define('DB_HOST', 'localhost');
define('DB_NAME', 'bistro_db');
define('DB_USER', 'root');
define('DB_PASS', '');    // ← Add your MySQL password here if set
```

### Step 5: Test the API
Visit: `http://localhost/bistro/api.php?action=get_menu`
You should see a JSON response with menu items.

---

## 🗄️ Database Structure

```
bistro_db
├── users           → Login accounts (admin + customers)
├── menu_items      → Restaurant menu
├── orders          → Customer orders
├── order_items     → Individual dishes per order
└── sessions        → Server-side sessions (optional)

Views:
├── v_orders_summary    → Orders with item counts
├── v_revenue_by_status → Revenue grouped by status
└── v_top_items         → Best-selling menu items

Stored Procedures:
└── place_order()       → Transaction-safe order creation
```

---

## 🔌 API Endpoints

All requests are POST with JSON body to `api.php`:

| Action | Required Fields | Description |
|--------|----------------|-------------|
| `login` | `identifier`, `password` | Login user |
| `register` | `name`, `email`, `password` | Register customer |
| `get_menu` | — | Get all menu items |
| `place_order` | `name`, `email`, `address`, `items[]`, `total` | Create order |
| `get_orders` | — | Get all orders (admin) |
| `update_status` | `order_id`, `status` | Update order status |
| `get_stats` | — | Dashboard statistics |

**Example fetch call from JavaScript:**
```javascript
const res = await fetch('http://localhost/bistro/api.php', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ action: 'login', identifier: 'johndoe', password: 'john123' })
});
const data = await res.json();
console.log(data); // { success: true, data: { id: 2, name: "John Doe", ... } }
```

---

## 🔒 Security Notes (for production)
- Hash passwords with `password_hash()` / `password_verify()`
- Add proper session/JWT authentication to admin endpoints
- Use environment variables for database credentials
- Enable HTTPS
