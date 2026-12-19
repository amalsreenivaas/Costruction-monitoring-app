# BuildTrack – Construction Workforce Management System

A complete, interactive Flutter (Material Design 3) Android mobile application designed for construction contractors and site workers to manage workforce attendance, daily wages, salary advances, deductions, payroll, payslips, leave requests, and construction sites.

> **Version 1 (Frontend Demo):** Runs completely offline with shared in-memory demo data across Admin and Worker roles. Architected with repository/service abstractions and centralized API configuration (`lib/core/constants/api_config.dart`) ready for future **Python Django REST Framework + PostgreSQL + JWT** integration without redesigning the UI.

---

## Demo Login Credentials

| Role | Username | Password | Account |
| :--- | :--- | :--- | :--- |
| **Admin (Contractor)** | `admin` | `admin123` | Vikram Deshmukh (Apex BuildTech Contractors Pvt. Ltd.) |
| **Worker** | `worker` | `worker123` | Rajesh Kumar (`WRK0001`, Plumber – ₹800/day) |

*(Any of the 15 demo workers can also sign in using their first name in lowercase or 10-digit mobile number with password `worker123`.)*

---

## Key Features Implemented

### Admin (Contractor) Module
- **Dashboard:** Live computed KPIs (Total Workers, Present/Absent/Leave Today, Pending Advances, Total Advance Paid, Monthly Wage Expense, Outstanding Advances), Attendance Donut Chart, Monthly Expense Bar Chart, Site-wise & Profession-wise workforce distribution, recent activity feeds.
- **Worker Management:** Search, filter by profession/status/site, auto-generated Worker IDs (`WRK0016+`), profile photo picker, full validation, activate/deactivate, worker profile with financial ledger & wage history.
- **Construction Site Management:** Add/edit sites, view site worker counts & today's attendance, assign and transfer workers between sites.
- **Attendance Register & Audit Trail:** Daily muster roll with date/site/trade/status filters, Admin correction modal with **mandatory reason**, complete correction audit trail, worker correction request review, PDF export.
- **Advance Management & Financial Ledger:** Approve, partially approve, or reject worker advance requests. Enforces the strict financial rule: **approving an advance never changes a worker's balance until actual cash/bank/UPI payment is recorded.** Includes worker-wise balances, repayment recording, authorized adjustments, and a full transaction ledger.
- **Wage Management:** Configure daily wage, monthly salary, hourly wage, overtime rate, and half-day rate with effective-dated wage revision history. Updated wages automatically apply to future payroll generations.
- **Payroll & PDF Payslips:** Weekly and monthly payroll generation using live attendance and wage rates, Draft -> Reviewed -> Finalized -> Partially Paid -> Paid workflow, automatic advance settlement on finalization (prevents double-deduction), locked finalized payroll with audited authorized adjustments, and professional **PDF Payslip preview/download**.
- **Leave Management:** Filterable leave queue with approve (auto-syncs to attendance) and reject (mandatory reason) actions.
- **Reports & Analytics:** 8 interactive reports (Daily/Monthly Attendance, Worker-wise Wages, Advances, Outstanding Advances, Salary Payments, Site-wise & Worker-wise Expenses) with charts, PDF export, and local Excel-compatible CSV export.

### Worker Module (Strictly Separated from Admin)
- **Worker Dashboard:** Simple, touch-friendly interface with live IST Check-In / Check-Out, monthly attendance, estimated earned wages, advance balance, latest salary, and quick action tiles.
- **Attendance:** Prevents duplicate check-ins and invalid check-outs, calculates working hours & overtime on check-out, displays simulated site GPS coordinates, monthly summary, history, and correction request submission.
- **Advances:** Submit new advance requests, track Pending / Approved / Paid / Rejected statuses, and view outstanding advance balance.
- **My Salary & Payslips:** Running current-month wage calculation, historical payslips, and PDF payslip download.
- **Transactions & Leaves & Profile:** Clear `+₹` / `-₹` transaction ledger, leave request form & status tracker, and limited editable contact/photo profile fields.

---

## How to Run the Project

### Prerequisites
- Flutter SDK installed (`flutter --version` — built & verified on Flutter 3.50.0 / Dart 3.14.0)
- Android Studio or VS Code with Flutter & Dart extensions
- Android Emulator or physical Android device (USB debugging enabled)

### Option 1: Terminal / VS Code
```bash
cd d:\AMAL\construction
flutter pub get
flutter run
```
To run static analysis and tests:
```bash
flutter analyze
flutter test
```

### Option 2: Android Studio
1. Open Android Studio and choose **Open** -> select `d:\AMAL\construction`.
2. Open `pubspec.yaml` and click **Pub get** (or run `flutter pub get` in the built-in Terminal).
3. Select an Android Emulator or connected Android device from the top toolbar.
4. Click the green **Run (`lib/main.dart`)** button.

---

## Project Architecture

```text
lib/
  main.dart
  core/
    constants/    # AppColors, AppConstants, ApiConfig (future Django REST URLs)
    theme/        # Material 3 Navy/Orange theme with Google Fonts
    routes/       # Role-guarded GoRouter navigation
    utils/        # INR (₹) & Asia/Kolkata IST formatters, validators, PDF/CSV generator
    widgets/      # Reusable widget exports
  models/         # 9 domain models with toJson/fromJson for future DRF integration
  services/       # Abstract service interfaces + LocalDemoStore & SecureTokenStorage
  providers/      # Provider ChangeNotifiers with cross-module reactivity
  screens/
    auth/         # Login screen with 1-tap demo role credentials
    admin/        # Dashboard, Workers, Sites, Attendance, Advances, Wages, Payroll, Leaves, Reports, More
    worker/       # Dashboard, Attendance, Advances, Salary, Transactions, Leaves, Profile
  widgets/        # StatCard, StatusBadge, SectionHeader, WorkerAvatar, ConfirmDialog, AppCard, EmptyState
```
