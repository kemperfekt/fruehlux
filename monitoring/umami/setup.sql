-- Runs at every start of the maintenance container; changes only what is missing.
-- Umami creates the account admin with a public default password. Replace it as
-- long as it is still the default; a password changed in Umami stays.
SET client_min_messages = warning;
CREATE EXTENSION IF NOT EXISTS pgcrypto;
UPDATE "user"
SET password = crypt(:'admin_password', gen_salt('bf', 10))
WHERE username = 'admin'
  -- pgcrypto writes the same bcrypt format under the older name $2a$.
  AND replace(password, '$2b$', '$2a$') = crypt('umami', replace(password, '$2b$', '$2a$'));

-- Websites that are counted. The ID is public: the counting script sends it.
INSERT INTO website (website_id, name, domain, user_id, created_by)
SELECT '6f0f5a3e-2f0b-4c55-9a53-6d1d6b7f3c21', 'attentionmatters.dev', 'attentionmatters.dev', user_id, user_id
FROM "user" WHERE username = 'admin'
ON CONFLICT (website_id) DO NOTHING;

-- Monthly totals without any visitor code (ADR-0037).
CREATE SCHEMA IF NOT EXISTS totals;
CREATE TABLE IF NOT EXISTS totals.monthly (
    month date NOT NULL,
    website_id uuid NOT NULL,
    kind text NOT NULL,
    name text NOT NULL,
    total bigint NOT NULL,
    PRIMARY KEY (month, website_id, kind, name)
);
