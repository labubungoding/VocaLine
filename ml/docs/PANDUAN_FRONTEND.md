# Patient Tablet Frontend Guide

For the API contract, see [API_KONTRAK.md](API_KONTRAK.md). The alarm, streaming, and service integration flow is described in [integrasi.md](integrasi.md). The runnable voice test page is `src/api/demo.html` (`/demo`).

## Load voice settings at startup

**Required:** Load all voice and VAD settings from `GET /api/tablet/voice-settings` when the tablet app starts and whenever a patient session begins. Do not hard-code voice or VAD values in frontend code, including speech-end silence, barge-in, fillers, pitch, and rate. This lets the ML team tune `config/suara.yaml` without redeploying the tablet.

- Request the endpoint through the backend, which adds `X-API-Key`. Never store the key on the tablet.
- Load settings **before** enabling the microphone, conversation mode, or Vine speech.
- On a network or server error, use the last successfully loaded settings from local storage and retry. If settings have never loaded, show an error and keep the microphone disabled.
- **The emergency button must not depend on these settings.** It sends an emergency alarm directly to the backend and can use the browser's default voice if settings are unavailable.

```js
let SUARA = null;
async function muatPengaturanSuara() {
  // The backend forwards this request to the ML service and adds X-API-Key.
  const r = await fetch(API_URL + "/tablet/voice-settings", {
    headers: { Authorization: "Bearer " + tokenTablet }
  });
  if (!r.ok) throw new Error("Could not load voice settings: HTTP " + r.status);
  SUARA = await r.json();
  localStorage.setItem("vine-pengaturan-suara", JSON.stringify(SUARA));
  return SUARA;
}
```

## Apply the settings

For each Web Speech API sentence, apply the expression and speech rate returned by the server:

```js
const e = SUARA.ekspresi[ekspresi] || SUARA.ekspresi.netral;
const p = SUARA.persona[persona];
u.rate  = clamp(kecepatan_bicara * e.rate * p.rate * kecepatanTambahan, SUARA.batas.rate.min, SUARA.batas.rate.maks);
u.pitch = clamp(e.pitch + p.pitch, SUARA.batas.pitch.min, SUARA.batas.pitch.maks);
```

Conversation-mode VAD (`@ricky0123/vad-web`, Silero v5):

```js
const v = SUARA.vad;
vad.MicVAD.new({
  model: "v5",
  positiveSpeechThreshold: v.ambang_bicara,
  negativeSpeechThreshold: Math.max(v.ambang_diam_min, v.ambang_bicara - v.selisih_ambang_diam),
  redemptionMs: v.diam_selesai_ms[persona],
  minSpeechMs: v.min_bicara_ms,
  preSpeechPadMs: v.pad_awal_ms,
  // ...
});
// Audio duration in ms: sampleCount * 1000 / v.laju_sampel_hz. Send mono WAV at this sample rate.
```

Other behavior that uses these settings (see `demo.html` for a complete example):

- **Barge-in:** Ignore speech that starts while Vine is talking unless the patient continues speaking for `vad.barge_in_ms` with probability at least `vad.ambang_barge_in`. Stop speech, clear the queue, and cancel the stream. Never interrupt the red alarm sentence.
- **Filler:** If the first response sentence has not arrived after `filler.filler_ms`, and the alarm level is green, speak a sentence from `filler.kalimat[persona]` using `filler.ekspresi` and `kecepatan_persona[persona]`.
- **Speech engine:** Wait `mesin_suara.jeda_setelah_batal_ms` after `cancel()` before calling `speak()`. If the first queued sentence has not started after `mesin_suara.batas_macet_ms`, retry the queue.
- **Patient voice commands** (`perintah` in the response): `volume_turun`, `volume_naik`, and `bicara_pelan` use `perintah_suara`. Start the session with `volume_awal` and `kecepatan_awal`.
- Use the current patient's persona when applying `diam_selesai_ms`.
