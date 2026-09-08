# Exercise: Multi-Account Guardrails, via the AWS Organizations Console

## Scenario

northwind-analytics just ran `start/setup-baseline-org.sh`, which created (or confirmed) an AWS Organization
and one organizational unit, `northwind-workloads`, meant to eventually hold the company's dev and prod
accounts. Right now that OU has **zero custom guardrails**, exactly the single-account-equivalent risk that
destroyed Code Spaces in 2014 (see [`../TUTORIAL.md`](../TUTORIAL.md)'s "Why This Matters"): nothing stops a
future member account in this OU from leaving the organization, disabling its audit trail, operating in an
unapproved region, or taking irreversible root-user actions.

Your job: author and attach four service control policies to the `northwind-workloads` OU, entirely through
the AWS Organizations console.

## Tasks

1. **Author and attach an SCP that denies leaving the organization.** Deny `organizations:LeaveOrganization`
   for every principal in the OU.
2. **Author and attach an SCP that denies disabling the audit trail.** Deny `cloudtrail:StopLogging`,
   `cloudtrail:DeleteTrail`, and `cloudtrail:UpdateTrail`.
3. **Author and attach a region-restriction SCP.** Deny everything unless the request's region is
   `us-east-1` or `eu-west-1` (pick whichever two regions make sense for you), with explicit exceptions for
   the AWS services that are inherently global (at minimum: IAM, Organizations, Route 53, CloudFront, Support,
   and STS) so you don't accidentally lock yourself out of managing IAM or the organization itself.
4. **Author and attach a root-user lockdown SCP.** Deny nearly everything for any principal matching the
   account root user's ARN pattern, leaving only the narrow set of actions that genuinely require root (at
   minimum, don't block IAM's own root credential management actions).
5. **Verify all four SCPs are attached** to the `northwind-workloads` OU and confirm, via the console's policy
   viewer or the AWS CLI, that each one's JSON matches what you intended.

## Acceptance criteria

- [ ] Four distinct SCPs exist, each with a name starting with `northwind-` (e.g.
      `northwind-deny-leave-org`, `northwind-deny-disable-cloudtrail`, `northwind-region-restriction`,
      `northwind-root-lockdown`).
- [ ] All four are attached to the `northwind-workloads` OU (not the organization root, and not any
      individual account).
- [ ] `aws organizations list-policies-for-target --target-id <ou-id> --filter SERVICE_CONTROL_POLICY` shows
      all four alongside the default `FullAWSAccess` policy.
- [ ] Each policy's JSON is valid IAM policy grammar (`Version`, `Statement`, `Effect`, `Action`, `Resource`,
      and, for the region-restriction policy, `Condition`).
- [ ] You can explain, for each SCP, exactly which real incident or enterprise risk it closes.

Don't read `ANSWER.md` until you've attempted every task.
