# Notes

## To do: reinstall on the M5 Mac

The Screen Recording permission fix (#10) is on `main` and works on the M1 Mac. It has
not been tried on the M5 yet. To pick it up there, from the repo folder:

```bash
git switch main && git pull --ff-only
./scripts/install-local.sh
```

1. If macOS asks to use the signing key, enter the Mac password and choose **Always Allow**.
2. In the iSnap window, choose **Open Settings** and turn on **iSnap** under Screen Recording.
3. Choose **Quit & Reopen**, then take a test screenshot with Option-Command-5.

Permissions and signing certificates are per Mac, so these steps are needed once on the M5
even though the M1 is already set up. Full Xcode is not required.

Unfinished: #11 makes the installer safer on other Macs and moves CI off the retired
`macos-14` runner. Check its CI results before merging. #9 is replaced by #10 and should
not be merged.
