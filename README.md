# Reticulum All-in-One

KXYZ's Ubuntu/WSL launcher and GitHub Pages reference for Reticulum connectivity through the Parallel public TCP entry point.

## Endpoint

`rns1.buildwithparallel.com:4242`

## Contents

- `index.html` — GitHub Pages website
- `style.css` — site styling
- `reticulum-all.sh` — Ubuntu/WSL Reticulum installer and manager
- `assets/reticulum-install.png` — installation screenshot
- `.github/workflows/pages.yml` — GitHub Pages deployment workflow

## Run the launcher

```bash
chmod +x reticulum-all.sh
./reticulum-all.sh
```

Choose `1) Full install + configure`.

The launcher creates a `TCPClientInterface` for the Parallel endpoint. It does not open a public listening TCP server on the local machine.

## GitHub Pages

Create a repository such as:

`reticulum-all-in-one`

Upload the repository contents, then enable GitHub Pages using the GitHub Actions deployment workflow.

Project Pages will normally be published at:

`https://kxyznew.github.io/reticulum-all-in-one/`

GitHub Pages is static hosting directly from a repository. See the official documentation for current Pages settings:
https://docs.github.com/en/pages/getting-started-with-github-pages/creating-a-github-pages-site

## Related projects

- https://rmap.world/
- https://github.com/buildwithparallel
- https://columba.network/
- https://ratspeak.org/
- https://buildwithparallel.com/
- https://github.com/markqvist/Reticulum

## Network note

A public TCP entry point provides connectivity to a Reticulum network. It should not be treated as an anonymity service or a replacement for a VPN/Tor.

Only connect to networks and destinations you are authorized to use.
