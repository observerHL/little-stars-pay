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
  owner_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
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

COMMENT ON TABLE businesses IS 'Registered small-business profiles for Uganda';

ALTER TABLE businesses ENABLE ROW LEVEL SECURITY;

-- Business profiles: only owners can read/update their own
CREATE POLICY "Businesses: owners can read own"
  ON businesses FOR SELECT
  USING (auth.uid()::text = owner_id::text);

CREATE POLICY "Businesses: owners can update own"
  ON businesses FOR UPDATE
  USING (auth.uid()::text = owner_id::text);

-- Allow authenticated users to insert during onboarding (demo-safe)
CREATE POLICY "Businesses: authenticated insert"
  ON businesses FOR INSERT
  TO authenticated
  WITH CHECK (true);

-- Demo fallback: allow authenticated users to read all profiles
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

COMMENT ON TABLE payment_requests IS 'Outstanding payment requests sent to customers';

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

-- Demo fallback
CREATE POLICY "Requests: demo insert"
  ON payment_requests FOR INSERT
  TO authenticated
  WITH CHECK (true);

CREATE POLICY "Requests: demo select"
  ON payment_requests FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Requests: demo update"
  ON payment_requests FOR UPDATE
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

COMMENT ON TABLE transactions IS 'Completed or attempted payment transactions';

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

CREATE POLICY "Transactions: demo update"
  ON transactions FOR UPDATE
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
