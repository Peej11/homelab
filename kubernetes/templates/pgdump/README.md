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

`restore/job.yaml` isn't applied by Flux. It pulls a dump from restic in an init container, then loads it with `pg_restore --clean --if-exists --no-owner --single-transaction --exit-on-error`, so any error rolls back the whole restore. Tested on 2026-12-23 by restoring worn into a scratch cluster: all 11 tables (438,618 rows), sequences, indexes and constraints matched the live database.

| Variable | Default | Notes |
|---|---|---|
| `PGDUMP_NAMESPACE` | | Namespace of the cluster. |
| `PGDUMP_CLUSTER` | | Cluster whose backups to read. |
| `PGDUMP_TARGET_CLUSTER` | `PGDUMP_CLUSTER` | Cluster to restore into. The Job connects with its `<cluster>-app` Secret. |
| `PGDUMP_SNAPSHOT` | `latest` | A restic snapshot ID, from `restic snapshots --host <cluster>`. |

Roles aren't in the dump. CNPG creates the app user when it bootstraps a cluster, and `--no-owner` makes that user the owner of everything restored.

### Into the live cluster

The Job carries the `<cluster>-pgdump` label, so the existing pgdump NetworkPolicies let it reach the cluster and B2.

1. Scale the app to 0 so nothing writes during the restore.
2. Render and apply the Job:

   ```sh
   PGDUMP_NAMESPACE=worn PGDUMP_CLUSTER=worn \
     flux envsubst --strict < kubernetes/templates/pgdump/restore/job.yaml | kubectl apply -f -
   ```

3. Check the logs for `restore finished`, delete the Job, and scale the app back up.

### Into a scratch cluster (restore test)

Create a one-instance `Cluster` with `bootstrap.initdb` using the same database and owner names as the source, and `inheritedMetadata.labels` so a temporary NetworkPolicy can match it. The namespaces are default-deny and the existing policies only cover the real cluster, so add an allow-all policy for that label and give the Job's pod the same label. Then set `PGDUMP_TARGET_CLUSTER` to the scratch cluster's name.

## Automatic restore

The `auto-restore` component adds a `<cluster>-pg-autorestore` Job that fills a new database from the latest dump. It's guarded, so it's safe to leave in place:

- The database already has tables: it does nothing.
- The repository doesn't exist yet (restic exit code 10) or has no snapshots for the host: it does nothing, and the app starts with an empty database.
- The repository can't be opened for any other reason, such as bad credentials or B2 being unreachable: it fails, and the app stays blocked rather than starting empty.

It restores as the `<cluster>-app` user with `--no-owner`, so everything ends up owned by the app's database owner.

- Backup and restore: keep `path: ./kubernetes/templates/pgdump`, add `components: [./auto-restore]`, `force: true` (Jobs are immutable) and `wait: true`, and make the app's Kustomization depend on it. Never put `force: true` on the `-db` Kustomization; forcing a CNPG Cluster deletes its volumes.
- Restore only (test installs and clones): `path: ./kubernetes/templates/pgdump/restore-only`.
- `PGDUMP_RESTORE_PATH` reads another cluster's repository, for example `mealie/mealie-pg`, and `PGDUMP_RESTORE_HOST` its restic host if the cluster name differs. Both default to this cluster's own.
