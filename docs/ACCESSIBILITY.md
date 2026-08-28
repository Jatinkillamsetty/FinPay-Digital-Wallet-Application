# FinPay WCAG 2.1 AA / AAA Accessibility & Persona Guide

Accessibility is engineered as a **first-class feature** of FinPay — not an afterthought.

## Diverse User Personas

| Persona | Needs | FinPay Adaptation |
| --- | --- | --- |
| **Standard User** | Fast daily payments, clean aesthetics | Balanced spacing, WCAG AA (4.5:1+), smooth transitions |
| **Low-Vision User** | Strong contrast, larger typography, crisp borders | WCAG AAA (7:1+) high-contrast theme, `1.25×` font scale, 2px borders, reduced motion |
| **Screen-Reader User** | Meaningful announcements & state changes | Verbose `Semantics` labels, `liveRegion` balance updates, semantic headers, QR fallback |
| **Motor-Impaired / One-Handed User** | Forgiving controls, minimal precision effort | `56dp` minimum touch targets, large keypad keys, reduced motion |
| **Cognitive Simplicity User** | Calm interface, clear step confirmation | Simplified dashboard hides secondary charts; mandatory 3-step transfer review |

## WCAG 2.1 Compliance Checklist

- **Perceivable**
  - Contrast ≥ 4.5:1 in Light & Dark themes; ≥ 7:1 in High-Contrast AAA mode.
  - Text scales smoothly from `90%` to `150%` via `MediaQuery.textScaler`.
  - Color is never the sole indicator (credit/debit also use `+`/`−` signs and directional arrows).
  - Tabular figures (`FontFeature.tabularFigures()`) prevent numeric layout shift.
- **Operable**
  - Minimum `48×48dp` interactive targets (`56×56dp` in Motor Friendly mode).
  - Reduced Motion disables decorative pulse and transition animations.
  - Keyboard-friendly forms with explicit `TextInputAction` flow.
- **Understandable**
  - Mandatory 3-step transfer flow (Recipient → Amount → Review & Confirm).
  - Inline validation messages explain **how** to fix an error.
  - Clear currency symbols and free/fee transparency before confirming.
- **Robust**
  - Semantic roles (`button`, `header`, `image`, `liveRegion`) across custom painters and controls.
