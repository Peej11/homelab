# VolSync template

Rendered once per PVC by a `<pvc>-volsync` Flux Kustomization in the app's `ks.yaml`. It creates a ReplicationSource, the restic repository Secret and a NetworkPolicy for the mover.

## Variables

| Variable | Required | Default | Notes |
|---|---|---|---|
| `VOLSYNC_NAMESPACE` | yes | | Namespace of the PVC. Also the first path segment of the restic repository. |
| `VOLSYNC_PVC` | yes | | PVC to back up. Names the ReplicationSource, Secret and NetworkPolicy. |
| `VOLSYNC_SCHEDULE` | yes | | Cron schedule, in UTC. |
| `VOLSYNC_UID` / `VOLSYNC_GID` | yes | | UID and GID that own the data. Use `0` for root-owned data and set `VOLSYNC_NONROOT: "false"`. |
| `VOLSYNC_NONROOT` | no | `true` | |
| `VOLSYNC_SNAPSHOTCLASS` | no | `rook-ceph-cephfs-snapclass` | Use `rook-ceph-rbd-snapclass` for `rook-cephbp` PVCs. |
| `VOLSYNC_CACHE_CAPACITY` | no | `1Gi` | |
| `VOLSYNC_MEMORY` | no | `512Mi` | |

The `VOLSYNC_B2_*` and `VOLSYNC_RESTIC_PASSWORD` values come from the `volsync-secrets` Secret, which Reflector copies from the `volsync` namespace. To add a namespace, list it in that Secret's reflector annotations.

## Restore

`restore/replicationdestination.yaml` isn't applied by Flux. To restore a PVC:

1. Scale the app to 0, or for a restore test, create an empty scratch PVC.
2. Render the template and apply it:

   ```sh
   VOLSYNC_NAMESPACE=grocy VOLSYNC_PVC=grocy VOLSYNC_DESTINATION_PVC=grocy VOLSYNC_UID=911 VOLSYNC_GID=911 \
     flux envsubst --strict < kubernetes/templates/volsync/restore/replicationdestination.yaml | kubectl apply -f -
   ```

3. Wait for `.status.latestMoverStatus.result` to be `Successful`, then delete the ReplicationDestination and scale the app back up.

To restore an older snapshot, add `restoreAsOf` or `previous` under `spec.restic`.

## Automatic restore

The `auto-restore` component makes a PVC restore itself from B2 when it's created. It adds the PVC itself, with a `dataSourceRef` to a `<pvc>-dst` ReplicationDestination that restores the latest snapshot once, plus a `<pvc>-volsync-restore` Secret for the repository it reads. The PVC carries `kustomize.toolkit.fluxcd.io/ssa: IfNotPresent`, so Flux creates it and never patches it: an existing PVC is left alone. An empty repository gives an empty volume.

- Backup and restore: keep `path: ./kubernetes/templates/volsync`, add `components: [./auto-restore]` and `VOLSYNC_CAPACITY`, set `wait: true`, and make the app's Kustomization depend on this one instead of the reverse.
- Restore only, with no backups of its own (test installs and clones): `path: ./kubernetes/templates/volsync/restore-only`.
- `VOLSYNC_RESTORE_PATH` reads another app's repository, for example `mealie/mealie`. It defaults to the PVC's own.
- `VOLSYNC_ACCESSMODE` and `VOLSYNC_STORAGECLASS` default to `ReadWriteMany` and `rook-cephfs`.
