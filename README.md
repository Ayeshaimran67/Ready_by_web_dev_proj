# ReadyBy — Campus Dining Platform

Order-ahead cafeteria app for campus. Students pick a cafeteria, choose a pickup slot and pay from prepaid credit. Staff run the kitchen queue and admins manage vouchers and staff accounts.

Cafeterias: **Tapal**, **Gritto**, **Sky Dhaba**, **Cafe 2 Go**.

---

## 1. Prerequisites

Everyone needs the same three things installed:

| Tool | Version | Check with |
|---|---|---|
| Node.js | 18 or newer | `node -v` |
| npm | comes with Node | `npm -v` |
| MySQL Server | **8.0.16 or newer** (older versions ignore `CHECK` constraints) | see below |

**Installing MySQL**
- **Windows:** install *MySQL Community Server* with the MySQL Installer from dev.mysql.com, or install XAMPP and start **MySQL** from its control panel. Remember the `root` password you set (XAMPP's is blank by default).
- **macOS:** `brew install mysql && brew services start mysql`
- **Linux:** `sudo apt install mysql-server && sudo systemctl start mysql`

Make sure the MySQL server is **running** before the next steps. You do **not** need the `mysql` command in your PATH.

---

## 2. First-time setup (same for everyone)

```bash
# 1. Get the code and open the project folder
git clone <repo-url>
cd Ready_by_web_dev_proj

# 2. Install backend dependencies
cd server
npm install

# 3. Create your own .env (never commit this file)
cp .env.example .env
```

Open `server/.env` and fill in **your own** MySQL login:

```
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=your_mysql_password
DB_NAME=readyby_db
```

> Leave `DB_PASSWORD=` empty if your MySQL root password is blank.
> Each person has their own `.env`; it is listed in `.gitignore` and must not be pushed.

```bash
# 4. Create the database and tables, then load the dummy data
node setup-db.js
```

You should see:

```
schema.sql executed: readyby_db and tables created
seed.sql executed: dummy data loaded
```

That's it: the database is ready and identical on every machine.

The setup is split into two files, so you can run each part on its own:

| Command | What it does |
|---|---|
| `node setup-db.js` | Runs both: creates the tables, then loads the dummy data |
| `node setup-db.js schema` | Creates the database and tables only (no data) |
| `node setup-db.js seed` | Empties the tables and reloads the dummy data only |

> ⚠️ `schema` **drops and recreates `readyby_db`**, erasing everything. `seed` empties every table and reloads the dummy data, so it also erases anything you added. Both are safe to re-run for a clean reset.

---

## 3. Run the app

```bash
cd server
npm start
```

Then open **http://localhost:3000** (or whichever port the server prints).
To browse only the static screens, you can also right-click `public/login.html` and choose **Open with Live Server**.

---

## 4. Database

Tables are defined in `schema.sql` and the dummy data is in `seed.sql` (both in the project root). `server/setup-db.js` loads them through `runSchema()` and `runSeed()` in `server/src/config/db.js`.

| Table | Purpose |
|---|---|
| `university_students` | University's list of enrolled students; sign-up is checked against it |
| `users` | Students, cafeteria staff and admins (`role` column) |
| `cafeterias` | One row per cafeteria: open/closed, busy level, opening hours, default slot limit |
| `pickup_slots` | Bookable time windows with a capacity per slot |
| `menu_items` | What each cafeteria cooks: price, prep time, availability |
| `orders` | One row per order, with status and cooking/ready/collected/cancelled times |
| `order_items` | Items in each order, with price and prep time snapshotted at order time |
| `vouchers` | Fixed-amount codes created by admins and redeemed by students |
| `transactions` | Ledger of every credit change (voucher, purchase, refund, cashout) |

Credit rules: balance is between Rs 0 and Rs 5,000, credit is loaded only by redeeming vouchers, and credit does not expire.

### Using the database in code

`server/src/config/db.js` exports the connection pool:

```javascript
const { pool } = require('./config/db');   // adjust the path to your file

const [rows] = await pool.query('SELECT * FROM cafeterias');
```

### Dummy data included (`seed.sql`)

- 4 cafeterias, 20 menu items, 16 pickup slots (today, 12:00–14:00)
- 10 users, 12 university students (2 not enrolled, so they cannot register)
- 6 orders covering every status (placed, preparing, ready, collected, cancelled and refunded)
- 12 vouchers (6 redeemed, 6 unused, e.g. `RB-7K4M-9QX2`) and a full transaction ledger

### Test accounts

| Role | Email | Password |
|---|---|---|
| Admin | `admin@readyby.edu.pk` | `Password@123` |
| Staff — Tapal | `tapal.staff@readyby.edu.pk` | `Temp@1234` (must change on first login) |
| Staff — Gritto | `gritto.staff@readyby.edu.pk` | `Temp@1234` (must change on first login) |
| Staff — Sky Dhaba | `skydhaba.staff@readyby.edu.pk` | `Temp@1234` (must change on first login) |
| Staff — Cafe 2 Go | `cafe2go.staff@readyby.edu.pk` | `Temp@1234` (must change on first login) |
| Student | `ayesha.khan@student.edu.pk` | `Password@123` |
| Student | `hamza.ali@student.edu.pk` | `Password@123` |
| Student | `sara.ahmed@student.edu.pk` | `Password@123` |
| Student | `zainab.raza@student.edu.pk` | `Password@123` |
| Student | `omar.siddiqui@student.edu.pk` | `Password@123` |

These are development-only accounts. Do not reuse these passwords anywhere real.

---

## 5. Troubleshooting

| Message | Cause and fix |
|---|---|
| `connect ECONNREFUSED` | MySQL isn't running. Start the MySQL service (or XAMPP's MySQL), then retry. |
| `Access denied for user 'root'` | Wrong `DB_USER` / `DB_PASSWORD` in `server/.env`. |
| `Cannot find module 'mysql2'` or `'dotenv'` | Run `npm install` inside the `server` folder. |
| `runSchema` or `runSeed is not a function` | `server/src/config/db.js` is an old copy. Pull the latest code. |
| `ENOENT ... schema.sql` or `seed.sql` | Both files must be in the project root, next to the `server` folder. |
| `Table ... doesn't exist` when seeding | Run `node setup-db.js schema` first (or just `node setup-db.js`). |
| `No database selected` | The pool in `db.js` needs `database: process.env.DB_NAME \|\| 'readyby_db'`. Run `node setup-db.js` once first so the database exists. |
| `mysql: command not found` | Not a problem. Use `node setup-db.js` instead of the `mysql` command. |

---

## 6. Project structure

```
Ready_by_web_dev_proj/
├── public/                  Static screens (login, home, menu, checkout, tracking,
│                            orders, balance, staff-*, admin-*)
├── schema.sql               Database + tables (drops and recreates readyby_db)
├── seed.sql                 Dummy data (re-runnable)
├── server/
│   ├── setup-db.js          Runs schema.sql and seed.sql (node setup-db.js [schema|seed])
│   ├── .env.example         Template for your own .env
│   └── src/
│       ├── config/db.js     MySQL pool, connectDB(), runSchema(), runSeed()
│       ├── controllers/
│       ├── middleware/
│       ├── models/
│       ├── routes/
│       ├── app.js
│       └── index.js
└── README.md
```

## 7. Screens

- `login.html`: login with one-click role switcher (Student, Staff, Admin, Temp Password)
- `reset-password.html`: first-login temporary password reset
- `home.html`: student home with **Tapal**, **Gritto**, **Sky Dhaba** and **Cafe 2 Go** and a *Fastest right now* filter
- `menu.html`: cafeteria menu, search and cart
- `checkout.html`: pickup slots, queue-aware ready estimate, balance deduction
- `tracking.html`: 4-stage progress tracker and Cancel & Refund
- `orders.html`: order history with status filters and Reorder
- `balance.html`: wallet balance, voucher redemption and transaction history
- `staff-dashboard.html`: incoming order queue with Mark Ready / Mark Collected
- `staff-menu.html`: item availability, price/prep-time editor, Normal / Busy / Very busy status
- `staff-stats.html`: daily summary and peak-hour chart
- `admin-vouchers.html`: voucher generator and redemption table
- `admin-staff.html`: staff account creation with temporary password