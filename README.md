# little-stars-pay

**Little Stars Pay** — Uganda small-business payment recordkeeping dashboard

A polished, responsive web app built for Ugandan small businesses to manage payment requests, track transactions, and register businesses. This is a **demo application** — no real payment processing, no sensitive data storage.

> ⚠️ **DEMO MODE** — All data is sample data. No real money is moved. No credentials, API keys, passwords, or private keys are stored. Payments are clearly labeled as demo until a verified provider is integrated.

---

## 📁 Repository Structure

```
├── README.md            ← You are here
├── index.html           ← Single-page responsive app (HTML/CSS/JS)
└── supabase/            ← Supabase schema & security policies
    └── schema.sql       ← Database schema with Row-Level Security
```

---

## 🚀 Quick Start

### 1. View the App (No Setup Required)

Simply open `index.html` in any modern browser. The app is fully client-side with vanilla HTML, CSS, and JavaScript. No build step or server required for the demo.

### 2. Deploy to GitHub Pages (Optional)

1. Go to **Settings → Pages** in this repository
2. Set the source to the `main` branch and `/ (root)` folder
3. Your app will be available at `https://observerHL.github.io/little-stars-pay/`

> ⚠️ **Do not deploy publicly** with real Supabase credentials. This demo does not include any live backend.

---

## 🧱 App Features

| Section | Description |
|---|---|
| **Dashboard** | Overview metrics (revenue, requests, customers, success rate) using clearly marked sample data |
| **Payment Requests** | Create and manage payment requests with customer name, amount, due date, and preferred method |
| **Transactions** | Full transaction history with status badges (Completed, Pending, Failed, Draft) |
| **Customer Payment Page** | Mock payment form for customers — collects name, phone, method; clearly labeled as demo |
| **Register Business** | Business self-registration/onboarding UI — collects business name, owner, phone, email, location, category, description |
| **Settings / Profile** | Business profile display, account settings, notification preferences, and payment provider setup area |

---

## 🔒 Security & Demo Safeguards

- **No fake live payment processing** — All payment forms trigger a demo alert
- **No sensitive data stored** — No bank credentials, API keys, passwords, or private keys
- **Demo labels everywhere** — Banners and badges clearly mark the app as a demo
- **Sample data only** — All metrics and transaction records are fictional sample data

---

## 🗄️ Supabase Backend (Optional)

To connect a real backend, create a Supabase project and add these environment variables to your deployment:

| Variable | Description |
|---|---|
| `VITE_SUPABASE_URL` | Your Supabase project URL (e.g., `https://xxxxx.supabase.co`) |
| `VITE_SUPABASE_ANON_KEY` | Your project's public anon key (safe to expose in frontend) |

> **NEVER** expose your `SUPABASE_SERVICE_ROLE_KEY` in frontend code. Use the anon key only, and enforce security via Row-Level Security (RLS) policies defined in `supabase/schema.sql`.

### Supabase SQL Schema

Run the following SQL in your Supabase SQL Editor to create the database schema:

```sql
-- =============================================
-- Little Stars Pay — Supabase SQL Schema
-- =============================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ------------------------------------------------
-- 1. Business Profiles
-- ------------------------------------------------
CREATE TABLE businesses (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  owner_name TEXT NOT NULL,
  phone TEXT NOT NULL,
  email TEXT,
  location TEXT,
  category TEXT,
  description TEXT,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- Business profiles: only owners can read/update their own
ALTER TABLE businesses ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Businesses: owners can read own"
  ON businesses FOR SELECT
  USING (auth.uid()::text = owner_id::text);

-- For demo mode, allow all authenticated users to read/write
-- (In production, properly link users to businesses)
CREATE POLICY "Businesses: authenticated insert"
  ON businesses FOR INSERT
  TO authenticated
  WITH CHECK (true);

CREATE POLICY "Businesses: authenticated select"
  ON businesses FOR SELECT
  TO authenticated
  USING (true);

-- ------------------------------------------------
-- 2. Payment Requests
-- ------------------------------------------------
CREATE TABLE payment_requests (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  business_id UUID REFERENCES businesses(id) ON DELETE CASCADE,
  customer_name TEXT NOT NULL,
  amount NUMERIC(15,2) NOT NULL,
  due_date DATE NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','pending','paid','overdue','cancelled')),
  payment_method TEXT,
  description TEXT,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE payment_requests ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Requests: businesses manage own"
  ON payment_requests FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM businesses
      WHERE businesses.id = payment_requests.business_id
      AND businesses.id = (auth.uid()::text)::uuid
    )
  );

-- Demo fallback: allow authenticated access
CREATE POLICY "Requests: demo insert"
  ON payment_requests FOR INSERT
  TO authenticated
  WITH CHECK (true);

CREATE POLICY "Requests: demo select"
  ON payment_requests FOR SELECT
  TO authenticated
  USING (true);

-- ------------------------------------------------
-- 3. Transactions
-- ------------------------------------------------
CREATE TABLE transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  business_id UUID REFERENCES businesses(id) ON DELETE CASCADE,
  request_id UUID REFERENCES payment_requests(id),
  customer_name TEXT NOT NULL,
  amount NUMERIC(15,2) NOT NULL,
  payment_method TEXT,
  status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','completed','pending','failed')),
  reference TEXT,
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Transactions: businesses manage own"
  ON transactions FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM businesses
      WHERE businesses.id = transactions.business_id
      AND businesses.id = (auth.uid()::text)::uuid
    )
  );

-- Demo fallback
CREATE POLICY "Transactions: demo insert"
  ON transactions FOR INSERT
  TO authenticated
  WITH CHECK (true);

CREATE POLICY "Transactions: demo select"
  ON transactions FOR SELECT
  TO authenticated
  USING (true);

-- ------------------------------------------------
-- 4. Update timestamps helper
-- ------------------------------------------------
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER businesses_updated_at
  BEFORE UPDATE ON businesses
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER payment_requests_updated_at
  BEFORE UPDATE ON payment_requests
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER transactions_updated_at
  BEFORE UPDATE ON transactions
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();
```

---

## 📱 Responsive Design

The app uses CSS custom properties and media queries for responsive behavior:

- **Desktop**: Sidebar navigation with full layout
- **Tablet/Mobile**: Collapsible sidebar (hamburger menu), stacked cards
- **Small screens**: Single-column stats grid, full-width tables with horizontal scroll

---

## 🔧 Technology Stack

| Layer | Technology |
|---|---|
| Frontend | Vanilla HTML5, CSS3 (custom properties), JavaScript (ES6+) |
| Backend (optional) | Supabase (PostgreSQL, Auth, Realtime) |
| Styling | Custom CSS with CSS Grid, Flexbox, media queries |
| Icons | Emoji-based (no external dependencies) |

No frameworks, no build tools, no external libraries.

---

## 📄 Available Payment Providers (Not Configured in Demo)

To enable real payments, integrate one of these verified providers:

1. **MTN Mobile Money Uganda API**
2. **Airtel Money Uganda API**
3. **Flutterwave**
4. **Paystack**
5. **Bank Transfer (via API)**

> In production, credentials for these providers should be stored server-side only — never in the frontend or in the repository.

---

## 🛑 What This App Does NOT Do

- ❌ Process real payments
- ❌ Store bank credentials, API keys, passwords, or private keys
- ❌ Make API calls to any payment provider
- ❌ Collect or store sensitive personal data
- ❌ Deploy to a public URL without proper credentials

---

## 📝 License

This project is provided as-is for demonstration purposes.
