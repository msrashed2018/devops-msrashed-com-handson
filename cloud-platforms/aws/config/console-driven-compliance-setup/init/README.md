# init: empty starting point

Nothing is built yet. Before running `start/setup-vulnerable-bucket.sh`, confirm you're pointed at the
right AWS account and region, this exercise creates real resources, and you do not want to run it
against a shared/production account:

```bash
aws sts get-caller-identity
aws configure get region
```

If either command fails or points at the wrong account, fix your AWS CLI configuration (`aws configure`
or `AWS_PROFILE`) before continuing to `start/`.
