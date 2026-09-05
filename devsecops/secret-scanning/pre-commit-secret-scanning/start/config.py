"""checkout-notifier configuration.

WARNING — this is the point of this demo: these are hardcoded credentials
sitting directly in source control, exactly the "sin" DevSecOps Part 4
(Secrets Management & IAM) warns about. Both values below are well-known,
publicly-documented EXAMPLE credentials — AWS's own official example access
key, and a synthetic Stripe-shaped test string — not real, live secrets. But
a secret scanner can't (and shouldn't) tell "obviously fake" apart from
"actually leaked" just by looking at the string shape. That's exactly why
this file exists: to give gitleaks/trufflehog something real to find.
"""

AWS_ACCESS_KEY_ID = "AKIAIOSFODNN7EXAMPLE"  # AWS's own published example access key
AWS_SECRET_ACCESS_KEY = "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"  # AWS's own published example secret key
AWS_REGION = "us-east-1"
ORDER_EVENTS_BUCKET = "checkout-notifier-order-events"

STRIPE_WEBHOOK_SIGNING_SECRET = "whsec_examplekeydonotusethisinrealcode00000"  # synthetic, Stripe-shaped placeholder
