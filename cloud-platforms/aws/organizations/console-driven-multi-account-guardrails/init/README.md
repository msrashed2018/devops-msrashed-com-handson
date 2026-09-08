# init: empty starting point

Nothing is built yet. Before running `start/setup-baseline-org.sh`, confirm you're pointed at the right AWS
account and that you understand what it's about to do (create an AWS Organization if this account doesn't
already have one, and create one new organizational unit):

```bash
aws sts get-caller-identity
aws organizations describe-organization 2>&1 || echo "not currently in an organization"
```

If `describe-organization` succeeds and shows an organization you don't recognize or don't control, **stop**:
this is not your sandbox to experiment in. If it fails with `AWSOrganizationsNotInUseException`, you're not
yet part of any organization, and `start/setup-baseline-org.sh` will create one with this account as its
management account.
