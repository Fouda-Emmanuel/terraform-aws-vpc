## Summary
<!-- Describe what this change does and why. -->

## Architectural Checklist
- [ ] Follows `AGENTS.md` scope and standards (no `count` indexing, no auto-derived CIDRs, database RT has no default internet route)
- [ ] Variables have types, descriptions, `nullable` settings, and `validation` blocks where applicable
- [ ] Outputs have clear descriptions and maintain backward compatibility (or breaking changes are flagged)
- [ ] Examples (`examples/basic`, `examples/complete`) and mocked `terraform test` suites updated

## Offline Verification
- [ ] `terraform fmt -check -recursive`
- [ ] `terraform validate` (root and examples)
- [ ] `terraform test`
- [ ] `tflint --recursive`
- [ ] `trivy config --exit-code 1 .`
- [ ] `terraform-docs` sync check
