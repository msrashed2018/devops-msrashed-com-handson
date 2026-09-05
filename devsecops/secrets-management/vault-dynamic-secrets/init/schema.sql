CREATE TABLE IF NOT EXISTS orders (
    id SERIAL PRIMARY KEY,
    customer_email TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending'
);

INSERT INTO orders (customer_email, status) VALUES
    ('alice@example.com', 'shipped'),
    ('bob@example.com', 'pending')
ON CONFLICT DO NOTHING;
