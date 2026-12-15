# ML Service API Contract

This document describes the endpoints used by the frontend and backend. The full flow and other endpoints (`/process-audio`, `/converse-stream`, `/greeting`, `/reminder`, and `/reset-session`) are described in [the integration guide](integrasi.md).

Inference and data endpoints require the `X-API-Key` header, matching `ML_API_KEY` in `.env`. The key is held by the backend and must never be stored on the tablet or in frontend code. `/health`, FastAPI's API documentation, and the optional `/demo` page do not use this header. `/demo` is served only when `VINE_DEMO_PAGE=1`.

| Status | Meaning |
| --- | --- |
| 401 | `X-API-Key` is missing or incorrect |
| 503 | `ML_API_KEY` is not configured on the server |

## `GET /pengaturan-suara`

Returns the Vine voice and voice activity detection (VAD) settings from `config/suara.yaml`.
The frontend must load these settings when it starts and must not hard-code voice or VAD values.
See the [frontend guide](PANDUAN_FRONTEND.md) for usage.

- Header: `X-API-Key` (sent by the backend; see above)
- Body: none
- The YAML file is read on each request. Changes apply on the next request without restarting the server.

### Example response (`200`)

```json
{
  "ekspresi": {"senang": {"pitch": 1.15, "rate": 1.05}, "netral": {"pitch": 1.0, "rate": 1.0}, "...": {}},
  "persona": {"remaja": {"pitch": 0.05, "rate": 1.0}, "dewasa": {"pitch": 0.0, "rate": 1.0},
              "lansia": {"pitch": -0.05, "rate": 0.95}},
  "batas": {"rate": {"min": 0.5, "maks": 2.0}, "pitch": {"min": 0.0, "maks": 2.0}},
  "vad": {
    "diam_selesai_ms": {"remaja": 1000, "dewasa": 1200, "lansia": 1600},
    "diam_manual_ms": {"min": 300, "maks": 3000, "langkah": 100},
    "min_bicara_ms": 400,
    "pad_awal_ms": 300,
    "ambang_bicara": 0.5,
    "selisih_ambang_diam": 0.15,
    "ambang_diam_min": 0.05,
    "barge_in_ms": 300,
    "ambang_barge_in": 0.8,
    "laju_sampel_hz": 16000
  },
  "filler": {"filler_ms": 700, "ekspresi": "netral",
             "kalimat": {"remaja": ["Hmm...", "..."], "dewasa": ["..."], "lansia": ["Iya, {sapaan}...", "..."]}},
  "mesin_suara": {"jeda_setelah_batal_ms": 350, "batas_macet_ms": 5000, "periksa_ms": 100},
  "perintah_suara": {"volume_awal": 1.0, "volume_langkah": 0.3, "volume_min": 0.2, "volume_maks": 1.0,
                     "kecepatan_awal": 1.0, "kecepatan_langkah": 0.15, "kecepatan_min": 0.6},
  "rekaman": {"min_ukuran_byte": 2000},
  "kecepatan_persona": {"remaja": 1.05, "dewasa": 1.0, "lansia": 0.85}
}
```

Values above are examples and may change. Always use the values returned by the endpoint.

| Field | Meaning |
| --- | --- |
| `ekspresi.<ekspresi>.pitch/rate` | Vine pitch and speech-rate multiplier for each expression (`senang`, `antusias`, `empati`, `tenang`, `bercanda`, `serius`, `netral`) |
| `persona.<persona>.pitch/rate` | Per-persona pitch adjustment (added) and speech-rate adjustment (multiplied) |
| `batas.rate`, `batas.pitch` | Final rate and pitch limits after applying the formula |
| `vad.diam_selesai_ms.<persona>` | Silence after speech before the utterance is considered complete (`redemptionMs` in vad-web) |
| `vad.diam_manual_ms` | Manual silence range, for the test page only |
| `vad.min_bicara_ms` | Ignore speech shorter than this duration, such as a cough or "um" (`minSpeechMs`) |
| `vad.pad_awal_ms` | Audio included from before speech starts (`preSpeechPadMs`) |
| `vad.ambang_bicara` | Speech probability needed to start speech (`positiveSpeechThreshold`) |
| `vad.selisih_ambang_diam`, `vad.ambang_diam_min` | `negativeSpeechThreshold = max(ambang_diam_min, ambang_bicara - selisih_ambang_diam)` |
| `vad.barge_in_ms`, `vad.ambang_barge_in` | Continuous speech duration and probability required for the patient to interrupt Vine |
| `vad.laju_sampel_hz` | Audio sample rate sent to the server; the model requires 16000 Hz |
| `filler.filler_ms` | Wait time before speaking a filler if the first response sentence has not arrived |
| `filler.ekspresi`, `filler.kalimat.<persona>` | Filler expression and sentence choices (`{sapaan}` is a form of address such as "Pak" or "Bu") |
| `mesin_suara.jeda_setelah_batal_ms` | Delay after `cancel()` before calling `speak()` to avoid browser speech engine stalls |
| `mesin_suara.batas_macet_ms` | Time before an unspoken leading queue item is treated as stalled and retried |
| `mesin_suara.periksa_ms` | Speech engine check interval |
| `perintah_suara.*` | Initial values and step sizes for voice commands to change volume or slow speech |
| `rekaman.min_ukuran_byte` | Recordings smaller than this are treated as too short |
| `kecepatan_persona.<persona>` | Base speech rate per persona, used for fillers and emergency speech before a server response arrives |

### Errors

| Status | Meaning | Frontend behavior |
| --- | --- | --- |
| 401 / 503 | Key is incorrect or missing | Show a configuration error |
| 500 | `config/suara.yaml` is invalid; `detail` identifies the problem | Use the last successfully loaded settings, as described in the frontend guide |
