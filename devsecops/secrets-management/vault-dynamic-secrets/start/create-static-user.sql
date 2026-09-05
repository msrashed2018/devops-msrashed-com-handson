-- The static, shared credential start/app.py hardcodes — see QUESTION.md.
CREATE USER checkout_app WITH PASSWORD 'checkout_app_static_password';
GRANT SELECT ON orders TO checkout_app;
