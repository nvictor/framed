# Plan

- [x] Why isn't Framed using `nvictor/macos-releases`?
- [x] Confirm that no workflow references `FRAMED_PROVISIONING_PROFILE`.
- [x] Confirm that the most recent release ran after the workflow stopped referencing the secret.
- [x] Delete the `FRAMED_PROVISIONING_PROFILE` secret from `nvictor/framed` after both checks pass.
- [x] Verify that `FRAMED_PROVISIONING_PROFILE` is absent from the repository's GitHub secrets.
- [ ] Optionally delete the Framed provisioning profile in the Apple Developer portal if nothing else uses it.
