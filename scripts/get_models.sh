#!/bin/sh
# Downloads the two models that are too big for git (Release "models-v1") into src/models/ and checks them.
# Needs the GitHub command-line tool (gh), signed in with access to this private repository.
# Run from the repository folder:  sh scripts/get_models.sh
set -e
gh release download models-v1 --repo zeal-arch/water-meter-yolo-model --dir src/models --clobber
cd src/models && shasum -a 256 -c SHA256SUMS && rm SHA256SUMS
echo "Models ready."
