# Sending body measurements to Dinatos by webhook

A scale, a script or another app can post a body measurement to Dinatos whenever it has one. Each reading is added to your measurements, the same as one you enter in the app.

## 1. Create a key for the sender

1. Open **Settings -> API keys -> Create key**.
2. Name it after the sender, for example "Scale webhook".
3. Copy the key. The app shows it only once.

Make one key per sender. If a sender stops being wanted, delete its key on the same screen, and only that sender is cut off.

## 2. Give the sender this address

```text
https://dinatos.example.com/webhooks/measurements/dnk_your-key-here
```

Use your own address and your key. Send the reading as a `POST` with a JSON body, with `Content-Type: application/json`. No login header is needed: the key in the address is the credential.

```bash
curl -X POST "https://dinatos.example.com/webhooks/measurements/dnk_your-key-here" \
    -H "Content-Type: application/json" \
    -d '{"weight_kg": 71.4, "fat_percent": 18.2}'
```

A successful call returns `201` and the stored measurement.

## Fields

Every field is optional, and a field you leave out is left empty. The names are the ones the app uses:

| Field | Meaning |
|---|---|
| `measured_at` | When the reading was taken, as an ISO 8601 time such as `2026-12-21T07:30:00Z`. Leave it out to record the time the reading arrives. |
| `weight_kg`, `fat_percent`, `muscle_mass_kg`, `bone_mass_kg`, `bmi`, `water_percent`, `visceral_fat`, ... | The measurements themselves. |
| `dci_kcal`, `metabolic_age` | Whole numbers. |
| `neck_cm`, `chest_cm`, `left_bicep_cm`, ... | Circumferences, in centimetres. |

## Keep the key private

The key is in the address, so anyone who sees the address can post readings as you. Some proxies and servers log full addresses. Use `https://` only, and give each sender its own key. If the address leaks, delete the key and create a new one.

## Errors

- `401`: the key is wrong, or it was deleted.
- `422`: a field has a value that doesn't fit, such as text in a number field.
