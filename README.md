# ReadyBy — Campus Dining Platform

Complete interactive web application with all Student, Staff, and Admin screens wired together.

## How to Run
1. Extract this ZIP folder.
2. Open the folder in **VS Code**.
3. Either:
   - Right-click `public/login.html` and click **Open with Live Server**, OR
   - Run `npm install` followed by `npm start` in the terminal and open `http://localhost:3000`.

## Included Screens & Connected Flows
- `public/login.html` — Login with one-click role switcher (Student, Staff, Admin, Temp Password)
- `public/reset-password.html` — First-login temporary password reset flow
- `public/home.html` — Student Home with **Tapal**, **Gritto**, **Sky Dhaba**, and **Cafe2Go** + *Fastest right now* filter
- `public/menu.html` — Dynamic cafeteria menu, category tabs, search, and interactive cart
- `public/checkout.html` — Pickup time slots, queue-aware ready estimate, and balance deduction
- `public/tracking.html` — 4-stage live progress tracker, **Cancel & Refund** modal, and kitchen stage simulator
- `public/orders.html` — Order history with status filters and one-tap **Reorder**
- `public/balance.html` — Wallet balance, voucher redemption (`RB-7K4M-9QX2`), and transaction history
- `public/staff-dashboard.html` — Staff incoming order queue with **Mark Ready** / **Mark Collected**
- `public/staff-menu.html` — Item availability toggles, price/prep-time editor, and **Normal / Busy / Very busy** kitchen status
- `public/staff-stats.html` — Daily order summary and peak-hour bar chart
- `public/admin-vouchers.html` — Voucher generator and redemption table
- `public/admin-staff.html` — Staff account provisioning with temporary password modal
- `schema.sql` & `config/db.js` — Ready-to-import MySQL database schema and connection pool
