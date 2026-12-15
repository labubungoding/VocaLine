# Vine Model Accuracy Report

As of October 31, 2026. The figures below were produced with:

```bash
python training/prepare_data.py --task intent
python training/prepare_data.py --task emotion
python training/train_baseline.py
python training/cross_validate.py --task intent
python training/cross_validate.py --task emotion
```

## Summary

| Model | Task | Accuracy | Notes |
| --- | --- | --- | --- |
| Baseline (TF-IDF + Logistic Regression), **measured** | Intent (5 labels) | **86.7% ± 2.5** | 5-fold cross-validation, 3 repeats |
| Baseline, **measured** | Emotion (4 labels) | **76.4% ± 4.3** | 5-fold cross-validation, 3 repeats |
| Baseline, **measured** | Red-alarm recall (rules + model, emergency threshold 0.30) | **93.7%** | Red-alarm precision: 72% |
| IndoBERT, **measured** (Colab) | Intent | **91.5%** test, 88.9% realistic evaluation | Baseline on the same test set: 82.9% |
| IndoBERT, **measured** | Emotion (threshold 0.6) | **88.3%** test, 90.6% realistic evaluation | Baseline on the same test set: 66.7% |
| IndoBERT + blood-related rule, **measured** | Red-alarm recall | **100%** test (90% precision), 100% realistic evaluation (85.7% precision) | Identical at emergency thresholds 0.3, 0.4, and 0.5 |

The team trained IndoBERT in Google Colab (October 31, 2026). Before adding the "blood loss" rule, IndoBERT red-alarm recall was 94.4% on the test set and 91.7% on the realistic evaluation set. The missed examples were "I coughed up blood" and "blood is leaking from my stitches." Because the rule was added after reviewing those errors, the 100% recall on these sets is overly optimistic. The final figure must be measured on a blind test set.

IndoBERT false alarms included "I feel like going home soon," "be quiet for a moment, I want to sleep," and "they said someone will visit me tomorrow." Results were identical at thresholds 0.3, 0.4, and 0.5, so the threshold was not the cause. Add similar examples to the correct labels. The emergency threshold remains 0.30.

## Dataset

| Dataset | Original utterances | Labels | After augmentation (training) |
| --- | ---: | --- | ---: |
| Intent (alarm) | 546 | darurat 122, bantuan 125, pertanyaan_medis 99, perintah 99, ngobrol 101 | 864 |
| Emotion | 394 | ceria 97, sedih 99, marah 99, netral 99 | 622 |
| Realistic intent evaluation | 54 | Held out; not used for training | No augmentation |
| Realistic emotion evaluation | 32 | Held out; not used for training | No augmentation |
| Required emergency scenarios | 14 | All must map to red | No augmentation |

Augmentation (pronoun variation, negation, particles, and light typos) is applied only to training data after the split, so it does not leak into the test set.

## Iteration results

| Step | Intent accuracy (CV) | Red-alarm recall (CV) |
| --- | ---: | ---: |
| Initial dataset (496 utterances) | 84.5% | 86.8% |
| Add 25 emergency utterances (stroke signs and everyday terms for fainting) and 25 mild complaints; add stroke and "semaput" rules | 86.7% | 92.1% |
| Set emergency threshold to 0.30 (emergency wins at probability >= 30%) | 85.2% | 93.7% |

## Emergency-threshold effect (baseline model, CV)

| Threshold | Red recall | Red precision | Intent accuracy |
| --- | ---: | ---: | ---: |
| 1.0 (no threshold) | 92.1% | 78.5% | 86.7% |
| 0.4 | 92.1% | 77.6% | 86.6% |
| **0.3 (used)** | **93.7%** | **72.4%** | **85.2%** |
| 0.2 | 95.4% | 62.9% | 82.3% |

Threshold 0.3 was chosen as a compromise for the baseline model. After IndoBERT training, the threshold was recalibrated with `evaluate_intent.py --ambang-darurat`.

## Common baseline errors

- **Mild complaints classified as emergencies**, such as "my back hurts." The word "hurts" appears frequently in emergency examples. This was reduced by adding mild complaints to the assistance label.
- **Neutral emotion confused with sadness or happiness** in sentences mentioning family, such as "my child is coming tonight."
- **Subtle anger not detected**, such as "I have told you many times." IndoBERT may do better because it models context rather than relying only on words.

## Limitations

1. **One person wrote all utterances.** The style is consistent, so accuracy on real patient speech may be lower.
2. **The realistic evaluation set has already been reviewed.** Emergency word rules were changed after errors on this set, so 100% recall is overly optimistic. For a final presentation figure, ask 2–3 people outside the ML team to write 50 new utterances that nobody on the team has seen, then evaluate with `evaluate_intent.py`.
3. **Whisper errors are not included.** These figures use correct text. Incorrect transcripts in the live system will lower accuracy. Measure this with `training/evaluate_stt.py` using team recordings.
4. **The test set is small** (about 15 utterances per label), so a single error shifts accuracy by about 6%. The primary figures therefore use cross-validation.
