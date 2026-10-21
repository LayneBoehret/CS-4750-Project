import json
from pathlib import Path

import pandas as pd

root = Path(__file__).resolve().parent.parent

with open(root / "data" / "raw" / "export.geojson", encoding="utf-8") as file:
    data = json.load(file)


def clean(value):
    return str(value).strip() if value is not None else ""


rows = []

for feature in data["features"]:
    properties = feature["properties"]
    longitude, latitude = feature["geometry"]["coordinates"][:2]

    street = " ".join(
        part for part in [
            clean(properties.get("addr:housenumber")),
            clean(properties.get("addr:street")),
        ]
        if part
    )

    row = {
        "osm_id": properties.get("@id", feature.get("id", "")),
        "name": clean(properties.get("name")),
        "street": street,
        "unit": clean(properties.get("addr:unit")),
        "city": clean(properties.get("addr:city")),
        "state": clean(properties.get("addr:state")),
        "zip_code": clean(properties.get("addr:postcode")),
        "phone": clean(
            properties.get("phone") or properties.get("contact:phone")
        ),
        "latitude": latitude,
        "longitude": longitude,
        "price_range": "",  # Not provided: leave unknown.
        "cuisine": clean(properties.get("cuisine")),
        "opening_hours": clean(properties.get("opening_hours")),
        "website": clean(
            properties.get("website") or properties.get("contact:website")
        ),
    }

    required = [
        "name", "street", "city", "state", "zip_code", "price_range"
    ]
    row["missing_required"] = ", ".join(
        field for field in required if row[field] == ""
    )

    rows.append(row)

df = pd.DataFrame(rows)

# Flag matching names and addresses; don't automatically delete them.
df["possible_duplicate"] = df.duplicated(
    subset=["name", "street", "zip_code"],
    keep=False,
)

output = root / "data" / "processed" / "restaurants_review.csv"
df.to_csv(output, index=False, encoding="utf-8-sig")

print(f"Saved {len(df)} entries to {output.name}")