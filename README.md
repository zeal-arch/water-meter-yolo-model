# Water meter reader

Reads the number on the counter of a water flow meter from a photo. Send it a photo address and it answers with the
reading, or with a reason why it could not read it.

**[Architecture](architecture/README.md)** · **[MIT licence](LICENSE)** · **[API details](api_spec.yml)**

**Rule: refuse rather than guess.** A wrong reading is worse than no reading. If the photo is not clear enough, the
service says so and asks for a new photo.

## What the model sees

<p align="center"><img src="architecture/example_reading.jpg" alt="A water meter photo with the counter found and each wheel read" width="600"></p>

Blue box: the counter it found. Green boxes: each wheel, with the digit and how sure the model is (out of 100). Red
box: the last wheel is red, so it shows tenths and the reading gets a decimal point: **017095.6**.

## What it needs

- A computer with **Python 3.12** and about **2 GB of free memory**. No graphics card is needed.
- **Two model files** that are too big for GitHub's normal storage, attached to the release "models-v1".
  `scripts/get_models.sh` downloads and checks them.
- Optional: a **PostgreSQL** database to keep a record of each reading. The table is in `db_schema.sql`; the settings are
  `METER_DB_HOST`, `METER_DB_PORT`, `METER_DB_NAME`, `METER_DB_USERNAME` and `METER_DB_PASSWORD`. Without a database
  the service still reads photos.

## How to run it

```bash
sh scripts/get_models.sh                       # once: the two big models
python3.12 -m venv venv && source venv/bin/activate
pip install -r requirements.lock
python src/run.py                              # the service starts on port 8000
```

Send it a photo address:

```
POST http://localhost:8000/v1/extract-reading
{"imageURL": "https://.../meter.jpg"}
```

The answer has a status:

| Status | Meaning |
| --- | --- |
| `SUCCESS` | The reading, e.g. `009757.4` |
| `UNCLEAR` | A meter, but the photo is too blurry, dark or cut off; take a new photo |
| `NOMETER` | Not a meter (or a photo of a screen or of paper); not read |

Docker: see the `Dockerfile` (run `scripts/get_models.sh` first).

## The model

The reader is a chain of six small models. Each one can stop a photo it is not sure about.

| Step | What it does | Model | Learned from |
| --- | --- | --- | --- |
| 1. Screen check | Refuses photos of a phone or computer screen, or numbers on paper | CLIP ViT-B-32 + a small trained layer | 61,015 photos |
| 2. Turn upright | Finds out if the photo is sideways or upside down, and turns it | YOLO11n-cls | 710 + 4,159 photos |
| 3. Quality check | Refuses blurry, dark or unclear photos | ResNet-50 | tested on 1,076 photos |
| 4. Find the counter | Finds the row of number wheels | YOLOX-S | 7,622 photos |
| 5. Read the digits | Reads each wheel | YOLOX-S | 22,410 counter pictures |
| 6. Last wheel colour | A red last wheel is the decimal, so the reading gets a point (`009757.4`) | MobileNetV3-Small | 15,736 wheel pictures |

Everything runs on an ordinary processor. The architecture page explains each step.

### How well it reads

- **3,000 photos checked by eye:** when the service gives a number, it is right **99.6%** of the time (1,425 of 1,431).
- **1,906 photos with a checked answer:** 1,239 read right and 7 wrong. The rest were refused, mostly photos nobody
  could read.
- Some readable photos still get "take a new photo". This is on purpose: few wrong readings matter more than reading
  every photo.

### Photos that are not meters

Only a photo that shows a meter counter gets a reading. Anything else, including inappropriate photos, is refused and
never read. The service keeps no photo, only its address. Such photos must never be used for training or testing.

## Licence

The code and models in this repository are under the [MIT licence](LICENSE), except the parts below, which keep their
own licences:

| Part | Licence |
| --- | --- |
| Turn-upright model (`orientation_yolo11n_cls.onnx`) and the `ultralytics` library that loads it, from Ultralytics YOLO11 | AGPL-3.0 |
| Counter and digit models start from YOLOX-S (Megvii) | Apache-2.0 |
| Screen check starts from CLIP ViT-B-32 (OpenCLIP, LAION-2B weights) | MIT |
| Quality model starts from ResNet-50 (fastai / torchvision) | Apache-2.0 / BSD-3-Clause |
| Colour model starts from MobileNetV3-Small (torchvision) | BSD-3-Clause |

## Folders

- `src/`: the service; the models are in `src/models/`
- `training/`: the scripts that trained the quality, colour and turn-upright models (no photos)
- `architecture/`: how a photo is read, step by step
