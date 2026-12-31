# Archive

## ⭐ Favorite Banners (Bookmarked)

Run either command from the top folder of the repository. It only changes which banner the main README shows, so both designs stay safe. Commit and push to see the change on GitHub.

### ⭐ Favorite #1 (Active): v5 — Scattered Binary + Flaming Yaksha Mask

<img src="./yaksha-github-banner.v5.svg" alt="Banner v5: scattered 1s and 0s fall behind the Yaksha Linux wordmark" width="100%">

Single 1s and 0s drop slowly at random places behind the words, never over the mask. Each one is crimson or gold and keeps its color all the way down. The mask burns with forge fire, rising embers and glowing eyes.

Files: [`branding/banners/yaksha-banner-v5.svg`](../../branding/banners/yaksha-banner-v5.svg) (live) and [`yaksha-github-banner.v5.svg`](./yaksha-github-banner.v5.svg) (backup)

**Switch to v5:**

```bash
perl -pi -e 's{src="[^"]*banner[^"]*\.svg"}{src="./branding/banners/yaksha-banner-v5.svg"}' README.md
```

### ⭐ Favorite #2 (Alt): v4 — Matrix Columns + Flaming Yaksha Mask

<img src="./yaksha-github-banner.v4.svg" alt="Banner v4: columns of 1s and 0s fall behind the Yaksha Linux wordmark" width="100%">

Tall columns of 1s and 0s fall slowly behind the words like Matrix rain, never over the mask. Each column has a bright first digit and a tail that fades out. The mask has the same fire, embers and glowing eyes.

File: [`yaksha-github-banner.v4.svg`](./yaksha-github-banner.v4.svg)

**Switch to v4:**

```bash
perl -pi -e 's{src="[^"]*banner[^"]*\.svg"}{src="./docs/archive/yaksha-github-banner.v4.svg"}' README.md
```

## All versions

Earlier versions of the README and its banner. Nothing here goes into the ISO.

| File | What it looked like |
|---|---|
| [README.v0.md](./README.v0.md) | The first README. Its relative links only work from the top folder |
| [Banner v0](./yaksha-github-banner.v0.svg) | The original, without motion |
| [Banner v1](./yaksha-github-banner.v1.svg) | A quiet blade of light across the mask every 12 seconds |
| [Banner v2](./yaksha-github-banner.v2.svg) | Forge fire and embers, with lines of energy that run into the mask. Needs the most processor time |
| [Banner v3](./yaksha-github-banner.v3.svg) | The same fire, with packets of 1s and 0s that run into the mask |
| ⭐ [Banner v4](./yaksha-github-banner.v4.svg) | Columns of 1s and 0s that fall behind the words |
| ⭐ [Banner v5](./yaksha-github-banner.v5.svg) | Single 1s and 0s that drop at random places behind the words |
| [Banner v6](./yaksha-github-banner.v6.svg) | Short groups of smaller 1s and 0s behind the words |

To use any other version, run the v4 command above with that version's number in place of `v4`.

Earlier desktop looks are in [`branding/archive/`](../../branding/archive/README.md).
