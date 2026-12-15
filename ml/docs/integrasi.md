# ML Service Integration

This guide describes how the VocaLine backend and patient tablet use the ML service. The API field definitions are in [`src/api/schemas.py`](../src/api/schemas.py); the service API contract is in [API_KONTRAK.md](API_KONTRAK.md).

## Request flow

```text
Patient tablet --audio and tablet token--> VocaLine backend --X-API-Key--> ML service
      ^                                      |                                |
      |                                      +--save alarm and notify nurses--+
      +---------------- reply and alarm status ------------------------------+
```

The tablet does not call the ML service directly. The backend keeps `ML_API_KEY`, loads patient context, and decides when to create an alarm. The on-screen emergency button uses the backend alarm API and does not depend on ML availability.

## Patient tablet API

The tablet sends one utterance at a time to `POST /api/tablet/utterance` with its registered tablet bearer token:

```json
{
  "audio": "<base64 audio>",
  "retryCount": 0
}
```

The backend adds the bed ID, patient age, persona, and preferred name before forwarding audio to the ML service's `POST /process-audio` endpoint. The browser may record WebM/Opus; the ML service converts supported audio formats. Request size is limited by the backend configuration `MAX_AUDIO_BYTES`.

The tablet uses browser voice activity detection to decide when an utterance is complete. It must not record Vine's own speech as patient input. Vine-off mode still listens for the wake phrase; the backend uses the ML stream's `analisis` event to transcribe and check that phrase without waiting for a generated reply.

The tablet loads voice and VAD settings from `GET /api/tablet/voice-settings` using its bearer token. The backend requests `GET /pengaturan-suara` from the ML service using `X-API-Key`. See [the frontend guide](PANDUAN_FRONTEND.md) for applying these values.

The response from `/api/tablet/utterance` includes `transcript`, `reply`, `emotion`, `expression`, `retry`, `command`, `offerNurse`, `alarm`, and `meta`. If the ML result maps to red or orange, the backend stores an alarm and notifies connected nurse clients. The application's alarm levels are red, orange, and green; test alarms use a separate value.

The emergency button sends `POST /api/tablet/alarms` directly. It remains available if the ML service is unavailable. When the tablet is offline, its interface can queue an alarm and send it after reconnecting.

## Voice and response fields

For the full ML response, see `Jawaban` in `src/api/schemas.py`. Common fields:

| Field | Frontend use |
| --- | --- |
| `balasan_teks` | Speak with Web Speech API, unless server audio is returned |
| `balasan_audio` | Play the returned audio when not null |
| `kecepatan_bicara` | Set the browser utterance rate |
| `visual_vine` | Set Vine's visual state (`kuning`, `biru`, `tenang`, or `ramah`) |
| `ekspresi` | Set Vine's expression (`senang`, `antusias`, `empati`, `tenang`, `bercanda`, `serius`, or `netral`) |
| `perlu_tanya_ulang` | If true, increment `retryCount` for the next utterance; otherwise reset it to zero |
| `perintah` | Handle supported device commands such as volume changes, slower speech, Vine on/off, repeat, or silence |
| `maksud = "tidak_ada_ucapan"` | Ignore the response and do not speak |
| `waktu`, `penyedia` | Optional processing-time and provider details for monitoring |

The backend does not store the transcript or generated reply in the alarm row. Alarm summaries and other application records are stored according to the backend schema.

## ML service streaming endpoint

The ML service exposes `POST /converse-stream`. The request contains the same patient fields as `/process-audio`, plus exactly one of `audio` (base64) or `teks`:

```json
{
  "id_kasur": "B2-204-1",
  "audio": "<base64 audio>",
  "umur": 68,
  "persona": "lansia",
  "nama_panggilan": "Pak Yusuf",
  "jumlah_tanya_ulang": 0
}
```

This endpoint returns Server-Sent Events (`Content-Type: text/event-stream`). Events are sent in this order:

| Event | Meaning |
| --- | --- |
| `analisis` | Local transcription, intent, and alarm analysis. Sent before the generated reply. |
| `kalimat` | Zero or more complete response sentences, in order. |
| `selesai` | Final reply and processing metadata. |
| `galat` | An unexpected error. The stream then closes; any alarm already raised remains valid. |

An `analisis` event may be followed directly by `selesai` when no speech is detected. The final alarm level cannot be lower than the level in `analisis`. Malformed audio and invalid request data return HTTP 422 before streaming begins; unavailable speech processing returns HTTP 503 before streaming begins.

The current backend uses `/process-audio` for normal tablet conversation. It reads the `analisis` event from `/converse-stream` in Vine-off mode to check for the wake phrase. The stream API remains available for other backend integrations.

ML inference and data endpoints require `X-API-Key`. `/health`, FastAPI's API documentation, and `/demo` do not use this header. The demo page is served only when `VINE_DEMO_PAGE=1`. Provider overrides (`stt_provider` and `llm_provider`) are for the demo page only and are ignored when `VINE_DEMO_PAGE=0`.

## Greetings and reminders

The backend calls the ML service for greetings and reminders:

| Application event | ML endpoint | Notes |
| --- | --- | --- |
| Nurse activates a patient tablet | `POST /greeting` | The backend sends the patient and persona context to the tablet. |
| A configured schedule is due | `POST /reminder` | Types include `makan_pagi`, `makan_siang`, `makan_malam`, `kunjungan_dokter`, and `lainnya`. |
| Patient session ends | `POST /reset-session` | Clears ML conversation state for that bed. |

## Errors and fallback behavior

| HTTP status | Meaning | Application behavior |
| --- | --- | --- |
| 401 | ML API key is missing or incorrect | Check `ML_API_KEY` in the backend and ML service configuration. |
| 422 | Invalid request or unsupported audio | Ask the patient to repeat the utterance. |
| 503 | ML service or speech provider is unavailable | Show the resting state; keep the emergency button available. |
| Timeout | The ML service did not respond within `ML_TIMEOUT` | Show the resting state; keep the emergency button available. |
