# pgdump template

Rendered once per CloudNativePG cluster by a `<cluster>-pgdump` Flux Kustomization in the app's `ks.yaml`. It creates a CronJob, the restic repository Secret and two NetworkPolicies.

Each night the CronJob dumps the database with `pg_dump --format=custom` from the cluster's read-only service (`<cluster>-ro`) as the app user, then backs up the dump with restic to `<bucket>/<namespace>/<cluster>-pg` and keeps 14 daily, 4 weekly and 6 monthly snapshots. Restic encrypts the dump before it leaves the cluster.

## Variables

| Variable | Notes |
|---|---|
| `PGDUMP_NAMESPACE` | Namespace of the cluster. Also the first path segment of the restic repository. |
| `PGDUMP_CLUSTER` | Name of the CNPG cluster. The dump reads its `<cluster>-app` Secret. |
| `PGDUMP_SCHEDULE` | Cron schedule, in America/Chicago. |

The `VOLSYNC_B2_*` and `VOLSYNC_RESTIC_PASSWORD` values come from the `volsync-secrets` Secret, which Reflector copies from the `volsync` namespace. To add a namespace, list it in that Secret's reflector annotations.

## Run a backup now

```sh
kubectl -n worn create job --from=cronjob/worn-pgdump worn-pgdump-manual
```

## Restore

Roles aren't in the dump. CNPG creates the app user when it bootstraps a cluster, and the dump is taken with `--no-owner`, so restored objects belong to whoever runs `pg_restore`.

1. Scale the app to 0 so nothing writes during the restore.
2. Stream the latest dump out of restic and into the primary, using a pod in the namespace that has the `<cluster>-pgdump` and `<cluster>-app` Secrets:

   ```sh
   restic dump --host worn latest /dump/worn.dump > /tmp/worn.dump
   pg_restore --clean --if-exists --no-owner --dbname "$(cat /etc/app/uri)" /tmp/worn.dump
   ```

   Use `restic snapshots --host worn` and a snapshot ID instead of `latest` to restore an older night.
3. Scale the app back up.
