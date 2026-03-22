# Runbooks

Step-by-step remediation for common operational scenarios. Each runbook covers
one scenario and lists the **Symptom**, the **Cause**, and exact **Resolution**
commands you can copy-paste without further research.

| Runbook                                             | When to use                                                       |
| --------------------------------------------------- | ----------------------------------------------------------------- |
| [RDS connectivity via bastion](rds-connectivity.md) | Need direct database access from a workstation                    |
| [Database grants audit](database-grants.md)         | `permission denied for table` errors; post-migration grant check  |
| [Preview shared RDS update](preview-shared-rds.md)  | Manual Terraform apply on the preview-shared workspace            |
| [Pipeline re-trigger](pipeline-retrigger.md)        | CI failed due to runner flakiness, not application code           |
| [APP_SECRET rotation](app-secret-rotation.md)       | Scheduled or emergency rotation of the Symfony application secret |
| [Backup and restore](backup-restore.md)             | RDS snapshot restore, PITR restore, quarterly drill checklist     |
