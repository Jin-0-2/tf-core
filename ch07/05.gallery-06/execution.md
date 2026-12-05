## 1. dev
tf init -backend-config="env.dev.backend.hcl"

tf apply -var-file=env.dev.tfvars -target=module.network -auto-approve
tf destroy -var-file=env.dev.tfvars -auto-approve

## 2. prod
tf init -backend-config="env.prod.backend.hcl" -reconfigure

tf apply -var-file=env.prod.tfvars -target=module.network -auto-approve
tf destroy -var-file=env.prod.tfvars -auto-approve