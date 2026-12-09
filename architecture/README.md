# Architecture

How a photo becomes a reading. Each step can stop the photo and send back a reason instead of a reading.

```mermaid
flowchart TD
    A[Photo address] --> B[Download the photo<br/>refused if over 10 MB or 60 megapixels]
    B --> C{1. Screen check<br/>a screen or paper?}
    C -- yes --> N[NOMETER<br/>not read]
    C -- no --> D[2. Turn upright]
    D --> E{3. Quality check<br/>clear enough?}
    E -- no --> U[UNCLEAR<br/>take a new photo]
    E -- yes --> F{4. Find the counter<br/>row of wheels found?}
    F -- no --> U
    F -- yes --> G{5. Read the digits<br/>sure of every digit?<br/>same answer on every version?}
    G -- no --> U
    G -- yes --> H{6. Last wheel colour<br/>red or black, sure?}
    H -- unsure --> U
    H -- red --> R1[SUCCESS 009757.4]
    H -- black --> R2[SUCCESS 0097574]
```

An example: steps 4 to 6 on a real photo.

<p align="center"><img src="example_reading.jpg" alt="A water meter photo with the counter found and each wheel read" width="600"></p>

## The steps

**1. Screen check.** Some people send a photo of a phone or computer screen, or a number written on paper, instead of
the meter. The CLIP ViT-B-32 model looks at the whole photo and says meter, screen or paper. Screens and paper are
refused before any digit is read. It catches 91% of them and wrongly refuses 1 in 1,000 real meter photos.

**2. Turn upright.** Many photos are taken sideways or upside down. A small YOLO11n classifier says how far the photo is
turned (0, 90, 180 or 270 degrees), and the photo is turned back before the next steps. It only turns when it is at least
90% sure.

**3. Quality check.** A ResNet-50 model says if the photo is good enough to read: not too blurry, dark or cut off. A
photo it calls poor still goes on to the reader, but the reader then has to agree with itself on every version (step 5)
or the photo is refused.

**4. Find the counter.** A YOLOX-S model finds the counter window, the row of number wheels, in the full photo. It also
says how the counter is turned. The counter is cut out, turned upright and straightened.

**5. Read the digits.** A second YOLOX-S model reads each wheel in the cut-out counter (digits 0 to 9). Only digits on
one straight line, with the same height and an even spacing, count as the counter. Dial numbers and serial numbers are
left out. The counter is then read several times, from slightly different versions of the same cut-out (more
contrast, turned 3 degrees each way). The reading is kept only if the versions agree and every digit is at least 75%
sure. A wheel caught between two digits gives the digit that shows more.

**6. Last wheel colour.** On these meters a red last wheel shows tenths. A MobileNetV3-Small model looks at the last
two wheels side by side and says red or black. A red last wheel puts a decimal point before the last digit
(`0097574` becomes `009757.4`). If the model is unsure, the photo is refused, because a wrong colour makes the reading 10
times too big or too small.

## Where things are

| What | File |
| --- | --- |
| The web service (endpoints) | `src/routes.py` |
| The steps above, in order | `src/service/api/image_service.py` |
| Steps 4 to 6 (counter, digits, colour) | `src/service/vision/yolox_reader.py`, `src/service/vision/counter.py` |
| Screen check | `src/service/vision/screen_check.py` |
| Turn upright | `src/service/vision/orientation.py` |
| Quality check and shared helpers | `src/service/vision/inference_utils.py` |
| All settings, with what each one does | `src/conf/config.yaml` |
| The models | `src/models/` |
| Database record of each reading | `src/service/api/metadata_service.py`, `db_schema.sql` |

## Settings that can be changed without rebuilding

Set as environment variables:

| Setting | What it does |
| --- | --- |
| `METER_SCREEN_CHECK=off` | Reads photos of screens and paper instead of refusing them |
| `METER_ORIENTATION=off` | Reads photos as taken, without turning them |
| `METER_QUALITY_THRESHOLD` | How sure the quality check must be (0 to 1, default 0.65) |
| `METER_DB_*` | The database connection |
| `CONFIG_PATH` | Another settings file instead of `src/conf/config.yaml` |
