# init: empty starting point

`template.yaml` here is an empty, deployable stack (a single harmless `WaitConditionHandle` resource), nothing built yet. Confirm your AWS CLI identity/region before deploying `start/template.yaml`:

```bash
aws sts get-caller-identity
aws configure get region
```
