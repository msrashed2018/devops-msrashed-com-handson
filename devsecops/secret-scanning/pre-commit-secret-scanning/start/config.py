"""checkout-notifier configuration.

WARNING — this is the point of this demo: these are hardcoded credentials
sitting directly in source control, exactly the "sin" DevSecOps Part 4
(Secrets Management & IAM) warns about. Both values below are deliberately
fake, in the same style as AWS's own published example access key (note its
literal "EXAMPLE" suffix, breaking the string away from anything
real-looking) — not real, live secrets, and not close enough to a real
Stripe secret's format to ever validate against Stripe's API. A secret
scanner still can't (and shouldn't) tell "obviously fake" apart from
"actually leaked" just by looking at the string shape alone, which is
exactly why this file exists: to give gitleaks/trufflehog something real to
find. (An earlier, more realistic-looking placeholder here triggered a real
GitHub secret-scanning alert — read as an object lesson, not just a comment:
even a value written with "not real" in its own name can still look
plausible enough to a pattern-based scanner to fire. This value is
deliberately shaped to avoid that.)
"""

AWS_ACCESS_KEY_ID = "AKIAIOSFODNN7EXAMPLE"  # AWS's own published example access key
AWS_SECRET_ACCESS_KEY = "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"  # AWS's own published example secret key
AWS_REGION = "us-east-1"
ORDER_EVENTS_BUCKET = "checkout-notifier-order-events"

STRIPE_WEBHOOK_SIGNING_SECRET = "whsec_EXAMPLE_NOT_A_REAL_SECRET_00000000"  # deliberately fake — uppercase/underscores never appear in a real Stripe secret
